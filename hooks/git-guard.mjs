// Claude Code and Codex PreToolUse guard for Bash tool calls. Enforces hard git
// rules deterministically instead of relying on prose instructions:
//   - never bypass Git hooks (--no-verify / -n on commit, --no-verify on push)
//   - never commit directly on main
//   - never push to main (branch arg, refspec target, upstream, or a push of
//     every branch)
//   - never discard uncommitted work (reset --hard, path checkout, working-tree
//     restore, clean -f without -n)
//   - never force-push except with --force-with-lease
// Exit code 2 blocks the tool call and feeds stderr back to the agent.
//
// Tokens are stripped of surrounding quotes, so `bash -c 'git reset --hard'`
// is inspected like the bare command. The permission deny rules in the seeded
// settings miss these shell-wrapped forms (`bash -c`, `sh -c`, `eval`); this
// guard is what catches them in projects that enable it.
//
// This is a deterministic backstop, not a security boundary: token-level
// matching can be evaded with exotic quoting, and it over-blocks shell text
// that merely mentions a guarded git command, such as heredocs or a quoted
// `echo 'git reset --hard'`. Over-blocking is the accepted failure direction.
import { execFileSync, execSync } from "node:child_process";
import console from "node:console";
import path from "node:path";
import process from "node:process";

let raw = "";
process.stdin.setEncoding("utf8");
for await (const chunk of process.stdin) {
  raw += chunk;
}

let input;
try {
  input = JSON.parse(raw);
} catch {
  process.exit(0);
}

if (input.tool_name !== "Bash") {
  process.exit(0);
}
const command = input.tool_input?.command;
if (typeof command !== "string") {
  process.exit(0);
}

function block(message) {
  console.error(message);
  process.exit(2);
}

function stripQuotes(token) {
  return token.replace(/^["']|["']$/g, "");
}

function currentBranch(cwd) {
  try {
    return execSync("git branch --show-current", {
      cwd,
      encoding: "utf8",
      stdio: ["ignore", "pipe", "ignore"],
    }).trim();
  } catch {
    return "";
  }
}

// Git global options that consume the next token as their value, so the
// subcommand finder must skip them (`git -C /repo push ...`).
const globalOptionsWithValue = new Set([
  "-C",
  "-c",
  "--git-dir",
  "--work-tree",
  "--exec-path",
  "--namespace",
]);

// Where a plain `git push` can go: the branch Git resolves for a push, and the
// upstream. A branch created from origin/main tracks it, so a plain push lands
// on main once push.default is `upstream`, which the same command can set.
function plainPushReachesMain(cwd) {
  return ["@{push}", "@{upstream}"].some((ref) => {
    try {
      return execFileSync("git", ["rev-parse", "--symbolic-full-name", ref], {
        cwd,
        encoding: "utf8",
        stdio: ["ignore", "pipe", "ignore"],
      })
        .trim()
        .match(/^refs\/remotes\/[^/]+\/main$/);
    } catch {
      return false;
    }
  });
}

function parseGitInvocation(args) {
  let cwdOverride = null;
  let index = 0;
  while (index < args.length) {
    const token = args[index];
    if (!token.startsWith("-")) {
      break;
    }
    if (token === "-C") {
      cwdOverride = stripQuotes(args[index + 1] ?? "") || null;
      index += 2;
      continue;
    }
    if (token.startsWith("-C") && token.length > 2) {
      cwdOverride = stripQuotes(token.slice(2)) || null;
      index += 1;
      continue;
    }
    if (globalOptionsWithValue.has(token)) {
      index += 2;
      continue;
    }
    index += 1;
  }
  return {
    subcommand: args[index],
    rest: args.slice(index + 1),
    cwdOverride,
  };
}

function targetsMain(token) {
  const ref = stripQuotes(token).replace(/^\+/, "");
  return (
    ref === "main" ||
    ref === "origin/main" ||
    ref === "refs/heads/main" ||
    ref === "heads/main" ||
    ref.endsWith(":main") ||
    ref.endsWith(":refs/heads/main") ||
    ref.endsWith(":heads/main")
  );
}

// `:` pushes every branch both sides have, and a wildcard destination such as
// `refs/heads/*` can cover main without naming it.
function coversMain(ref) {
  if (ref === ":") {
    return true;
  }
  const destination = ref.slice(ref.indexOf(":") + 1);
  if (!destination.includes("*")) {
    return false;
  }
  const [before, after] = destination.split("*");
  return "refs/heads/main".startsWith(before) && "refs/heads/main".endsWith(after);
}

// Push-subcommand options that consume the next token as their value, so the
// refspec finder must skip them (`git push -o ci.skip origin HEAD`).
const pushOptionsWithValue = new Set([
  "-o",
  "--push-option",
  "--repo",
  "--receive-pack",
  "--exec",
]);

function pushPositionals(rest) {
  const positionals = [];
  let index = 0;
  while (index < rest.length) {
    const token = rest[index];
    if (pushOptionsWithValue.has(token)) {
      index += 2;
      continue;
    }
    if (token.startsWith("-")) {
      index += 1;
      continue;
    }
    positionals.push(stripQuotes(token).replace(/^\+/, ""));
    index += 1;
  }
  return positionals;
}

// Shell text has no one right token stream without a real shell parser, and a
// normalisation that exposes one spelling can hide another. So read the command
// two ways and block when either reading finds a violation: the reading of the
// text as written stays as it is, and the other can only add blocks.
//
// `inspectCommand` inspects each simple command separately, so a match in one
// segment cannot be hidden behind chaining or pipes, and tracks `cd` and
// `git checkout/switch main` across segments, so a chained
// `cd <main-checkout> && git commit` or `git checkout main && git commit` is
// still caught. `state` carries both; `programsOf` picks the tokens to inspect
// as git, and `onSegment` sees each segment before it is inspected.
function inspectCommand(text, separators, state, programsOf, onSegment) {
  for (const segment of text.split(separators)) {
    onSegment?.(segment, state);
    // Strip subshell/group punctuation so `(git push origin main)` still
    // tokenizes as a git command.
    const tokens = segment
      .trim()
      .split(/\s+/)
      .map((token) => stripQuotes(token.replace(/^[({]+|[)}]+$/g, "")));

    if (tokens[0] === "cd" && tokens[1]) {
      const target = stripQuotes(tokens[1]);
      if (!target.startsWith("-")) {
        state.cwd = path.resolve(state.cwd, target);
      }
      continue;
    }
    for (const index of programsOf(tokens)) {
      inspectGit(tokens.slice(index + 1), segment, state);
    }
  }
}

function firstGit(tokens) {
  const index = tokens.indexOf("git");
  return index === -1 ? [] : [index];
}

// A path ending in /git can be the program or just an argument, as in
// `GIT_DIR=/srv/git git push`, so take each one up to the first plain git.
function gitOrPathToGit(tokens) {
  const plain = tokens.indexOf("git");
  const paths = [...tokens.keys()].filter(
    (index) => tokens[index].endsWith("/git") && (plain === -1 || index < plain),
  );
  return [...paths, ...firstGit(tokens)];
}

// Takes `$(...)` and backtick substitutions out of a command, leaving a numbered
// variable in the place of each, and returns the commands inside them as well.
function splitSubstitutions(text) {
  const inner = [];
  let outer = "";
  let index = 0;
  while (index < text.length) {
    const open = text.startsWith("$(", index) ? 2 : text[index] === "`" ? 1 : 0;
    if (open === 0) {
      outer += text[index];
      index += 1;
      continue;
    }
    const start = index + open;
    let end = start;
    let depth = 1;
    while (end < text.length) {
      if (open === 1 && text[end] === "`") break;
      if (open === 2 && text[end] === "(") depth += 1;
      if (open === 2 && text[end] === ")" && (depth -= 1) === 0) break;
      end += 1;
    }
    outer += `$_${inner.length}_`;
    inner.push(text.slice(start, end));
    index = end + 1;
  }
  return { outer, inner };
}

// The text as the shell runs it: a backslash-newline joins lines, redirections
// such as `2>&1` and `main>log` are not arguments, a lone `&` ends a command,
// and a substitution is a command of its own, run where it appears.
const redirection = /(?:(?<=\s)\d+|&)?(?:>{1,2}[|&]?|<)[ \t]*[^\s;|&()<>]*/g;
function inspectAsRun(text, state) {
  const { outer, inner } = splitSubstitutions(text);
  const inspected = new Set();
  const inspectInner = (number, where) => {
    if (inner[number] !== undefined && !inspected.has(number)) {
      inspected.add(number);
      inspectAsRun(inner[number], { ...where });
    }
  };
  inspectCommand(
    outer.replace(redirection, " "),
    /&&|\|\||;|\||\n|&/,
    state,
    gitOrPathToGit,
    (segment, where) => {
      for (const [, number] of segment.matchAll(/\$_(\d+)_/g)) {
        inspectInner(Number(number), where);
      }
    },
  );
  // A substitution inside a dropped redirection was not seen above.
  inner.forEach((_, number) => inspectInner(number, state));
}

const startState = {
  cwd: typeof input.cwd === "string" ? input.cwd : process.cwd(),
  switchedToMain: false,
};
try {
  inspectCommand(command, /&&|\|\||;|\||\n/, { ...startState }, firstGit);
  inspectAsRun(command.replace(/\\\r?\n/g, " "), { ...startState });
} catch (error) {
  block(
    `Blocked by git-guard.mjs: it could not read this command (${error.message}). Split it into simpler commands.`,
  );
}
process.exit(0);

function inspectGit(args, segment, state) {
  const { subcommand, rest, cwdOverride } = parseGitInvocation(args);
  const gitCwd = cwdOverride
    ? path.resolve(state.cwd, cwdOverride)
    : state.cwd;

  if (subcommand === "checkout" || subcommand === "switch") {
    const branchTarget = rest.find((token) => !token.startsWith("-"));
    state.switchedToMain =
      branchTarget !== undefined
        ? stripQuotes(branchTarget) === "main"
        : state.switchedToMain;
  }

  if (subcommand === "reset" && rest.includes("--hard")) {
    block(
      "Blocked by git-guard.mjs: git reset --hard discards uncommitted work. Commit or stash first, or ask the user.",
    );
  }

  if (
    subcommand === "checkout" &&
    (rest.includes("--") || rest.includes("."))
  ) {
    block(
      "Blocked by git-guard.mjs: git checkout of paths discards uncommitted changes. Ask the user first.",
    );
  }

  if (subcommand === "restore") {
    const staged = rest.includes("--staged") || rest.includes("-S");
    const worktree = rest.includes("--worktree") || rest.includes("-W");
    if (!staged || worktree) {
      block(
        "Blocked by git-guard.mjs: git restore of the working tree discards uncommitted changes. Use --staged to unstage, or ask the user.",
      );
    }
  }

  if (subcommand === "clean") {
    const force = rest.some(
      (token) => token === "--force" || /^-[a-zA-Z]*f/.test(token),
    );
    const dryRun = rest.some(
      (token) => token === "--dry-run" || /^-[a-zA-Z]*n/.test(token),
    );
    if (force && !dryRun) {
      block(
        "Blocked by git-guard.mjs: git clean -f deletes untracked files permanently. Run git clean -n and ask the user.",
      );
    }
  }

  if (subcommand === "commit") {
    if (rest.includes("--no-verify") || rest.includes("-n")) {
      block(
        "Blocked by git-guard.mjs: git commit must not bypass hooks. Remove --no-verify/-n and let pre-commit hooks run.",
      );
    }
    if (state.switchedToMain || currentBranch(gitCwd) === "main") {
      block(
        "Blocked by git-guard.mjs: never commit directly on main. Create a feature/fix/docs/chore branch first.",
      );
    }
  }

  if (subcommand === "push") {
    if (rest.includes("--no-verify")) {
      block(
        "Blocked by git-guard.mjs: git push must not bypass hooks. Remove --no-verify and let pre-push hooks run.",
      );
    }
    if (rest.some(targetsMain)) {
      block(
        "Blocked by git-guard.mjs: never push to origin/main. Push the feature branch instead: git push -u origin HEAD.",
      );
    }
    const refspecs = pushPositionals(rest).slice(1);
    // Git accepts any unambiguous start of a long option.
    const pushesEveryBranch =
      rest.some((token) => /^--(?:all?|b[a-z]*|m[a-z]*)$/.test(token)) ||
      (refspecs.length === 0 && /push\.default[= ]matching/.test(command)) ||
      refspecs.some(coversMain);
    if (pushesEveryBranch) {
      block(
        "Blocked by git-guard.mjs: never push to origin/main, which a push of every branch includes. Push the feature branch instead: git push -u origin HEAD.",
      );
    }
    const forced = rest.some(
      (token) =>
        token === "--force" ||
        /^-[a-zA-Z]*f[a-zA-Z]*$/.test(token) ||
        (!token.startsWith("-") && token.startsWith("+")),
    );
    if (forced) {
      block(
        "Blocked by git-guard.mjs: plain force-pushes are not allowed. Use git push --force-with-lease --force-if-includes origin HEAD.",
      );
    }
    // A push with no refspec (or only HEAD) pushes the current branch, so
    // `git push` / `git push origin HEAD` from a main checkout targets main
    // without ever naming it. `@` is Git's short name for HEAD.
    // A variable or substitution may expand to the current branch's name.
    const pushesCurrentBranch =
      refspecs.length === 0 ||
      /[$`]/.test(segment) ||
      refspecs.some((ref) => ref === "HEAD" || ref === "@");
    if (
      pushesCurrentBranch &&
      (state.switchedToMain || currentBranch(gitCwd) === "main")
    ) {
      block(
        "Blocked by git-guard.mjs: never push while on main; the current branch would be pushed to origin/main. Switch to a feature branch first.",
      );
    }
    if (
      refspecs.length === 0 &&
      !rest.includes("--tags") &&
      plainPushReachesMain(gitCwd)
    ) {
      block(
        "Blocked by git-guard.mjs: never push to origin/main, which this branch tracks. Push the feature branch instead: git push -u origin HEAD.",
      );
    }
  }
}
