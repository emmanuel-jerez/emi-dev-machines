// Claude Code and Codex PreToolUse guard for Bash tool calls. Enforces hard git
// rules deterministically instead of relying on prose instructions:
//   - never bypass Git hooks (--no-verify / -n on commit, --no-verify on push)
//   - never commit directly on main
//   - never push to main (branch arg, refspec target, upstream, or a push of
//     every branch)
//   - never discard uncommitted work (reset --hard, path checkout, working-tree
//     restore, clean -f without -n)
//   - never force-push except with --force-with-lease
//   - never grant the exemption below
// Exit code 2 blocks the tool call and feeds stderr back to the agent.
//
// Tokens are stripped of surrounding quotes, so `bash -c 'git reset --hard'`
// is inspected like the bare command. The permission deny rules in the seeded
// settings miss these shell-wrapped forms (`bash -c`, `sh -c`, `eval`); this
// guard is what catches them.
//
// The owner can let agents commit on main and push to it in one clone, from
// their own terminal: git config --local agents.allowMain true. Only a plain
// commit or push that certainly runs in that clone is exempt; see
// dropExemptCommands. Every other rule still holds there. It prevents
// accidents: a script or a file tool can still set the value.
//
// This is a deterministic backstop, not a security boundary: token-level
// matching can be evaded with exotic quoting, and it over-blocks shell text
// that merely mentions a guarded git command, such as heredocs or a quoted
// `echo 'git reset --hard'`. Over-blocking is the accepted failure direction.
import { execFileSync } from "node:child_process";
import console from "node:console";
import { homedir } from "node:os";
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

// For the rules an exemption lifts: says what the owner, or the agent in an
// exempt clone, can do next.
function blockMain(message) {
  block(
    allowsMain(startState.cwd)
      ? `${message} The session's clone allows agents on main, but only as a plain git commit or git push to one of its remotes that certainly runs in it. Run that command alone, or as \`cd /absolute/path && git ...\` or \`git -C /absolute/path ...\`, with literal arguments and only common options.`
      : `${message} If the user wants agents on main in this clone, they can run \`git config --local agents.allowMain true\` in their own terminal. Do not run it for them.`,
  );
}

function stripQuotes(token) {
  return token.replace(/^["']|["']$/g, "");
}

function currentBranch(cwd) {
  return gitOutput(cwd, ["branch", "--show-current"]);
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
  return ["@{push}", "@{upstream}"].some((ref) =>
    /^refs\/remotes\/[^/]+\/main$/.test(gitOutput(cwd, ["rev-parse", "--symbolic-full-name", ref])),
  );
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
// several ways and block when any reading finds a violation: the reading of the
// text as written stays as it is, and the others can only add blocks.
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

// Whether the owner exempted the clone at `dir`. Only the clone's own config
// counts, so nothing checked in, inherited, or passed with `git -c` can grant it.
function allowsMain(dir) {
  return gitOutput(dir, ["config", "--local", "--no-includes", "--type=bool", "--get", "agents.allowMain"]) === "true";
}

function gitOutput(dir, args) {
  try {
    return execFileSync("git", args, {
      cwd: dir,
      encoding: "utf8",
      maxBuffer: 64 * 1024 * 1024,
      stdio: ["ignore", "pipe", "ignore"],
    }).trim();
  } catch (error) {
    // Too much output to read is not the same as none.
    if (error.code === "ENOBUFS") throw error;
    return "";
  }
}

// Reads a list of simple commands, or returns null for anything outside a small
// grammar: literal words, quotes, named variables, `&&`, `||`, `;`, `|`, lines,
// the redirections named below, and heredocs whose delimiter is quoted. Unlike
// the readings above, this one grants something, so it must never guess what
// the shell would do.
//
// A word is a string; one that holds a quoted variable contains a NUL, so it
// matches nothing literal; one the shell may split or expand is null.
function parseSimpleCommands(text) {
  if (/[\x00-\x08\x0b-\x1f\x7f]/.test(text)) return null;
  const commands = [];
  const heredocs = [];
  let words = [];
  let word;
  let splits = false;
  let start = -1;
  let plain = true;
  let index = 0;

  const endWord = () => {
    if (word !== undefined) words.push(splits ? null : word);
    word = undefined;
    splits = false;
  };
  const endCommand = (separator) => {
    endWord();
    if (words.length > 0) commands.push({ start, end: index, words, plain, separator });
    words = [];
    start = -1;
    plain = true;
  };
  const match = (pattern) => {
    pattern.lastIndex = index;
    return pattern.exec(text);
  };
  // Where the line that ends a heredoc starts, reading from `from`. A line that
  // only contains the delimiter can end it too: bash takes `EOF)` in `$(...)`.
  const heredocEnd = (from, delimiter) => {
    for (let line = from; line <= text.length; ) {
      const next = text.indexOf("\n", line);
      const end = next === -1 ? text.length : next;
      if (text.slice(line, end) === delimiter) return line;
      if (next === -1 || text.slice(line, end).includes(delimiter)) return -1;
      line = next + 1;
    }
    return -1;
  };
  const variable = /\$(?:[A-Za-z_]\w*|\{[A-Za-z_]\w*\})/y;

  while (index < text.length) {
    const char = text[index];
    if (char === "\n") {
      endCommand("\n");
      index += 1;
      while (heredocs.length > 0) {
        const delimiter = heredocs.shift();
        const end = heredocEnd(index, delimiter);
        if (end === -1) return null;
        index = end + delimiter.length;
        if (heredocs.length > 0 || text[index] === "\n") index += 1;
      }
      continue;
    }
    if (char === " " || char === "\t") {
      endWord();
      index += 1;
      if (text.startsWith("\\\n", index)) index += 2;
      continue;
    }
    if (word === undefined) {
      const redirect = match(/(?:(?:[12]|&)?>[ \t]*\/dev\/null|[12]?>&[12])(?=[\s;|]|$)/y);
      const heredoc = match(/<<[ \t]*(['"])(\w+)\1(?=[\s;|]|$)/y);
      if (redirect || heredoc) {
        if (start === -1) return null;
        if (heredoc) heredocs.push(heredoc[2]);
        plain = false;
        index += (redirect ?? heredoc)[0].length;
        continue;
      }
    }
    const separator = match(/&&|\|\||\|(?!&)|;(?!;)/y);
    if (separator) {
      endCommand(separator[0]);
      index += separator[0].length;
      continue;
    }
    if (start === -1) start = index;
    if (char === "'") {
      const end = text.indexOf("'", index + 1);
      if (end === -1) return null;
      word = (word ?? "") + text.slice(index + 1, end);
      index = end + 1;
    } else if (char === '"') {
      word ??= "";
      index += 1;
      while (text[index] !== '"') {
        if (index >= text.length || text[index] === "`") return null;
        if (text[index] === "\\") {
          const escaped = text[index + 1] ?? "";
          if (escaped === "\n") return null;
          word += /[$`"\\]/.test(escaped) ? escaped : `\\${escaped}`;
          index += 2;
        } else if (text[index] === "$") {
          // `"$(cat <<'EOF' ... EOF)"`, the usual way to pass a message of
          // several lines. The quoted delimiter means nothing in it expands.
          const message = match(/\$\(cat <<(['"])(\w+)\1\n/y);
          if (message) {
            const from = index + message[0].length;
            const end = heredocEnd(from, message[2]);
            if (end === -1) return null;
            index = end + message[2].length;
            const close = match(/\n[ \t]*\)/y);
            if (!close) return null;
            word += text.slice(from, end);
            index += close[0].length;
          } else {
            const name = match(variable);
            if (!name) return null;
            word += "\0";
            index += name[0].length;
          }
        } else {
          word += text[index];
          index += 1;
        }
      }
      index += 1;
    } else if (char === "$") {
      const name = match(variable);
      if (!name) return null;
      word ??= "";
      splits = true;
      index += name[0].length;
    } else if (/[\w./:@%+,=^-]/.test(char) && !(char === "=" && word === undefined)) {
      word = (word ?? "") + char;
      index += 1;
    } else if (char === "~" && word === undefined && text[index + 1] === "/") {
      word = homedir();
      index += 1;
    } else if ("*?[]{}~".includes(char)) {
      word ??= "";
      splits = true;
      index += 1;
    } else {
      return null;
    }
  }
  if (heredocs.length > 0) return null;
  endCommand("");
  return commands;
}

// A path the shell and this guard resolve alike.
function literalPath(word) {
  return typeof word === "string" &&
    path.isAbsolute(word) &&
    !word.includes("\0") &&
    // These mean something else in each process.
    !/^\/(?:proc|dev)(?:\/|$)/.test(path.normalize(word)) &&
    !word.split("/").includes("..")
    ? word
    : null;
}

// Splits `git [-C /absolute/path] <subcommand> ...`, or returns null.
function plainGit([program, ...args], dir) {
  if (program !== "git") return null;
  const [target, rest] = args[0] === "-C" ? [literalPath(args[1]), args.slice(2)] : [dir, args];
  return target ? { target, subcommand: rest[0], rest: rest.slice(1) } : null;
}

// Programs and Git subcommands that may run before an exempt command. None is a
// shell builtin that moves the shell or changes its environment. What a program
// does inside, such as a test script, is not seen.
const quietPrograms = new Set(
  (
    "echo true false pwd ls cat grep rg head tail wc sleep test mkdir touch " +
    "pnpm node make cargo go uv python3 ruff pytest tsc eslint prettier vitest gh-agent"
  ).split(" "),
);
const quietSubcommands = new Set("add status diff log show commit push tag rev-parse rm mv".split(" "));
// These can change which remote a push without one goes to.
const switchingSubcommands = new Set(["fetch", "pull", "branch", "checkout", "switch"]);
const plainFetchOptions = new Set([
  "--all", "--prune", "-p", "--tags", "-q", "--quiet", "--rebase", "-r", "--ff-only", "--autostash",
]);

function mayChangeUpstream({ subcommand, rest }) {
  const plainFetch =
    ["fetch", "pull"].includes(subcommand) &&
    rest.every((word) => word !== null && (!word.startsWith("-") || plainFetchOptions.has(word)));
  return switchingSubcommands.has(subcommand) && !plainFetch;
}

const plainPushOptions = new Set([
  "-u", "--set-upstream", "-q", "--quiet", "-v", "--verbose", "--progress", "--no-progress",
  "--porcelain", "-n", "--dry-run", "--tags", "--follow-tags", "--atomic",
]);
const plainCommitOption =
  /^(?:--|-[aqsv]+|--(?:all|quiet|verbose|signoff|amend|no-edit|allow-empty)|--(?:message|file|trailer)=.*)$/s;
const commitOptionWithValue = /^(?:-[aqsv]*[mF]|--(?:message|file|trailer))$/;

function isPlainCommit(words) {
  for (let index = 0; index < words.length; index += 1) {
    const word = words[index];
    if (word === null) return false;
    if (commitOptionWithValue.test(word)) {
      index += 1;
      if (typeof words[index] !== "string") return false;
    } else if (word.startsWith("-") ? !plainCommitOption.test(word) : word.includes("\0")) {
      return false;
    }
  }
  return true;
}

// The remote a push that names none goes to, as Git resolves it.
function defaultPushRemote(dir) {
  const branch = currentBranch(dir);
  return [`branch.${branch}.pushRemote`, "remote.pushDefault", `branch.${branch}.remote`]
    .map((key) => gitOutput(dir, ["config", "--get", key]))
    .find((value) => value !== "");
}

// Configured refspecs and mirrors can force or delete, and a recursive push
// reaches the submodules' remotes.
function hasRiskyPushConfig(dir) {
  const keys = "^(remote\\..*\\.(push|mirror)|submodule\\.recurse|push\\.recursesubmodules)$";
  return gitOutput(dir, ["config", "--get-regexp", keys])
    .split("\n")
    .some((line) => line !== "" && !/ (?:false|no|off|0)$/i.test(line));
}

// A push of named refs to one of the clone's own remotes.
function isPlainPush(words, dir, upstreamIsCertain) {
  if (words.includes(null)) return false;
  const [named, ...refspecs] = words.filter((word) => !word.startsWith("-"));
  const remotes = gitOutput(dir, ["remote"]).split("\n");
  const remote = named ?? defaultPushRemote(dir);
  return (
    words.every((word) => !word.startsWith("-") || plainPushOptions.has(word)) &&
    (named !== undefined || upstreamIsCertain) &&
    (remote === undefined || remotes.includes(remote)) &&
    !hasRiskyPushConfig(dir) &&
    refspecs.every((ref) => /^(?!0+(?::|$))[\w@][\w./@-]*(?::\w[\w./-]*)?$/.test(ref))
  );
}

function isExempt(git, upstreamIsCertain) {
  if (!git || !allowsMain(git.target)) return false;
  if (git.subcommand === "commit") return isPlainCommit(git.rest);
  return git.subcommand === "push" && isPlainPush(git.rest, git.target, upstreamIsCertain);
}

// The command with every exempt commit and push replaced by `true`. What is
// left is held to the main rules; the whole command is held to the others.
function dropExemptCommands(text, cwd) {
  const commands = parseSimpleCommands(text);
  if (!commands || commands.length === 0) return text;
  const [first] = commands;
  const moves =
    first.words[0] === "cd" && first.words.length === 2 && first.plain && first.separator === "&&";
  const dir = moves ? literalPath(first.words[1]) : cwd;
  let result = "";
  let copied = 0;
  let upstreamIsCertain = true;
  for (const { start, end, words, separator } of moves ? commands.slice(1) : commands) {
    const git = plainGit(words, dir);
    const exempt = isExempt(git, upstreamIsCertain);
    if (exempt) {
      result += `${text.slice(copied, start)}true `;
      copied = end;
    }
    // Past these the directory is no longer certain: an unknown command may
    // change it, and a failed `cd` skips only what `&&` and `|` join to it.
    const isQuiet = git
      ? quietSubcommands.has(git.subcommand) || switchingSubcommands.has(git.subcommand)
      : quietPrograms.has(words[0]);
    if (!isQuiet || (moves && !["&&", "|"].includes(separator))) break;
    // `push -u` sets the upstream to wherever it pushed.
    if (git && (mayChangeUpstream(git) || (git.subcommand === "push" && !exempt))) {
      upstreamIsCertain = false;
    }
  }
  return result + text.slice(copied);
}

// A command may name the exemption only to read or remove it, search for it, or
// commit text about it, with nothing else in it but these.
const readingPrograms = new Set(["cd", "grep", "rg", "cat", "echo", "head", "tail", "wc", "true"]);
const readingSubcommands = new Set(["log", "grep", "diff", "show", "status", "add", "commit", "push"]);
const readOption = "--(?:local|global|bool|type=bool|get|get-all|unset|unset-all|show-origin|show-scope)";
const configReads = new RegExp(
  `^(?:(?:get |unset )?(?:${readOption} )*agents\\.allowmain|(?:${readOption} )*(?:--list|-l|list))$`,
  "i",
);

function mayGrantExemption(text) {
  if (!/allowmain/i.test(text.replace(/["'\\\s]/g, ""))) return false;
  const commands = parseSimpleCommands(text);
  return !commands?.every(({ words }) => {
    if (readingPrograms.has(words[0])) return true;
    const git = plainGit(words, "/");
    if (git?.subcommand === "config") return configReads.test(git.rest.join(" "));
    return readingSubcommands.has(git?.subcommand);
  });
}

const startState = {
  cwd: typeof input.cwd === "string" ? input.cwd : process.cwd(),
  switchedToMain: false,
  protectMain: true,
};
function inspectEveryWay(text, state) {
  inspectCommand(text, /&&|\|\||;|\||\n/, { ...state }, firstGit);
  const joined = text.replace(/\\\r?\n/g, " ");
  inspectAsRun(joined, { ...state });
  // A comment's words would pass for refspecs, as in `git push # note`. A `#`
  // in quotes looks the same here, so this too can only add blocks.
  const uncommented = joined.replace(/(^|[\s;&|(])#[^\n]*/g, "$1");
  if (uncommented !== joined) {
    inspectAsRun(uncommented, { ...state });
  }
}
try {
  if (mayGrantExemption(command)) {
    blockExemption();
  }
  const rest = dropExemptCommands(command, startState.cwd);
  inspectEveryWay(rest, startState);
  if (rest !== command) {
    inspectEveryWay(command, { ...startState, protectMain: false });
  }
} catch (error) {
  block(
    `Blocked by git-guard.mjs: it could not read this command (${error.message}). Split it into simpler commands.`,
  );
}
process.exit(0);

function blockExemption() {
  block(
    "Blocked by git-guard.mjs: only the user may let agents commit on main or push to it, by setting agents.allowMain in their own terminal. Ask them. To write text that mentions the setting, use the file tools.",
  );
}

// Renaming a section to `agents` can grant the exemption without naming it.
function writesExemption(subcommand, rest) {
  return subcommand === "config" && rest.some((token) => /rename-section/.test(token)) && rest.some((token) => /agents/i.test(token));
}

function inspectGit(args, segment, state) {
  const { subcommand, rest, cwdOverride } = parseGitInvocation(args);
  const gitCwd = cwdOverride
    ? path.resolve(state.cwd, cwdOverride)
    : state.cwd;

  if (writesExemption(subcommand, rest)) {
    blockExemption();
  }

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
    if (
      state.protectMain &&
      (state.switchedToMain || currentBranch(gitCwd) === "main")
    ) {
      blockMain(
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
    if (state.protectMain && rest.some(targetsMain)) {
      blockMain(
        "Blocked by git-guard.mjs: never push to origin/main. Push the feature branch instead: git push -u origin HEAD.",
      );
    }
    const refspecs = pushPositionals(rest).slice(1);
    // Git accepts any unambiguous start of a long option.
    const pushesEveryBranch =
      rest.some((token) => /^--(?:all?|b[a-z]*|m[a-z]*)$/.test(token)) ||
      (refspecs.length === 0 && /push\.default[= ]matching/.test(command)) ||
      refspecs.some(coversMain);
    if (state.protectMain && pushesEveryBranch) {
      blockMain(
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
      state.protectMain &&
      pushesCurrentBranch &&
      (state.switchedToMain || currentBranch(gitCwd) === "main")
    ) {
      blockMain(
        "Blocked by git-guard.mjs: never push while on main; the current branch would be pushed to origin/main. Switch to a feature branch first.",
      );
    }
    if (
      state.protectMain &&
      refspecs.length === 0 &&
      !rest.includes("--tags") &&
      plainPushReachesMain(gitCwd)
    ) {
      blockMain(
        "Blocked by git-guard.mjs: never push to origin/main, which this branch tracks. Push the feature branch instead: git push -u origin HEAD.",
      );
    }
  }
}
