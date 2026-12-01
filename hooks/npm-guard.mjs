// PreToolUse guard for Bash tool calls, shared by Claude Code and Codex. Both
// clients send the same payload ({ tool_name: "Bash", tool_input: { command } })
// and treat exit code 2 as a block whose stderr is fed back to the agent.
//
// Keeps agents on pnpm deterministically instead of relying on prose:
//   - blocks npm subcommands that install, remove, update, link, or execute
//     packages (npm run, npm view, npm -v, and other read-only calls pass)
//   - blocks every npx call; agents use pnpm dlx or pnpm exec instead
//
// This only runs for agent tool calls. Programs that run npm themselves, and
// people typing in a terminal, are not affected by it.
//
// The command is read with a small quote-aware shell lexer, so a guarded call
// is found wherever a command can start (after `;`, `&&`, `|`, `&`, `then`,
// `do`, a case pattern, inside `$(...)`, backticks, or `bash -c`), while text
// inside quotes, such as a commit message or a grep pattern, is not a command.
//
// This is a deterministic backstop, not a security boundary: indirection such
// as `eval`, variables, or scripts written to disk can evade it, and it may
// over-block, for example heredoc lines or anything after a wrapper such as
// `sudo` or `xargs`. Over-blocking is the accepted failure direction.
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

// npm subcommands, with npm's own aliases, that change installed packages or
// the lockfile, or download and run package code.
const blockedNpmSubcommands = new Set([
  // install
  "install", "i", "in", "ins", "inst", "insta", "instal", "isnt", "isnta",
  "isntal", "isntall", "add",
  // ci
  "ci", "clean-install", "ic", "install-clean", "isntall-clean",
  // install-test
  "install-test", "it", "install-ci-test", "cit", "clean-install-test", "sit",
  // update
  "update", "up", "upgrade", "udpate",
  // uninstall
  "uninstall", "unlink", "remove", "rm", "r", "un",
  // link
  "link", "ln",
  // exec (what npx runs) and init/create (which run npx create-*)
  "exec", "x", "init", "create", "innit",
  // lockfile and node_modules rewrites
  "dedupe", "ddp", "prune", "rebuild", "rb",
]);

// npm subcommands whose arguments name scripts or help topics, not further
// subcommands, so `npm run install` runs a script and is allowed.
const npmSubcommandsWithFreeArgs = new Set([
  "run", "run-script", "rum", "urn", "test", "t", "tst", "start", "stop",
  "restart", "help",
]);

// Commands that run their arguments as another command. Their own options
// can take values (`sudo -u root`, `timeout 60`), so the guard looks past them
// for the next npm, npx, shell, or wrapper token rather than parsing them.
const wrapperCommands = new Set([
  "sudo",
  "env",
  "command",
  "exec",
  "time",
  "timeout",
  "nohup",
  "nice",
  "xargs",
  "suite-slot",
]);
const shellCommands = new Set(["sh", "bash", "zsh", "dash"]);
const programsOfInterest = new Set([
  "npm",
  "npx",
  ...wrapperCommands,
  ...shellCommands,
]);

// Common npm options that take a separate value, skipped with it so a value
// such as the directory in `npm --prefix test install` is never read as a
// subcommand.
const npmOptionsWithValue = new Set([
  "-C", "--prefix", "-w", "--workspace", "--userconfig", "--globalconfig",
  "--cache", "--registry", "--loglevel", "--omit", "--include", "--tag",
  "--otp", "--script-shell",
]);

// Any other npm option may also take a value (`npm --json-file x install`),
// and listing every such option is not practical, so scan the arguments for a
// blocked subcommand until a subcommand whose arguments are free-form.
// `npm audit` is read-only, but `npm audit fix` installs and rewrites the
// lockfile.
function blockedNpmSubcommand(args) {
  for (const [position, token] of args.entries()) {
    if (token.startsWith("-")) {
      continue;
    }
    if (npmOptionsWithValue.has(args[position - 1])) {
      continue;
    }
    if (blockedNpmSubcommands.has(token)) {
      return token;
    }
    if (token === "audit") {
      return args.slice(position + 1).includes("fix") ? "audit fix" : undefined;
    }
    if (npmSubcommandsWithFreeArgs.has(token)) {
      return undefined;
    }
  }
  return undefined;
}

// Shell reserved words that can stand where a command starts without being
// one (`then npm ci`, `do npm install`, `! npm ci`, `{ npm ci; }`).
const reservedWords = new Set([
  "if", "then", "else", "elif", "fi", "while", "until", "do", "done", "!",
  "{", "}", "esac",
]);

const controlOperators = [
  ";;&", ";;", ";&", "&&", "||", "|&", ";", "&", "|", "(", ")", "\n",
];
const redirectionOperators = [
  "&>>", "<<<", "<<-", "<<", ">>", "&>", ">&", "<&", "<>", ">|", ">", "<",
];

// Index of the `)` that closes a `$(` whose body starts at `start`, skipping
// quoted text; the end of the text when it is unbalanced.
function closingParen(text, start) {
  let depth = 1;
  let quote = "";
  for (let index = start; index < text.length; index += 1) {
    const char = text[index];
    if (quote) {
      if (char === quote) {
        quote = "";
      }
    } else if (char === "'" || char === '"') {
      quote = char;
    } else if (char === "(") {
      depth += 1;
    } else if (char === ")") {
      depth -= 1;
      if (depth === 0) {
        return index;
      }
    }
  }
  return text.length;
}

// Splits shell text into words (quotes removed) and operators. The bodies of
// command substitutions are collected in `nested` and checked as scripts of
// their own.
function lex(text, nested) {
  const tokens = [];
  let word = null;
  let index = 0;
  const append = (value) => {
    word = (word ?? "") + value;
  };
  const flush = () => {
    if (word !== null) {
      tokens.push({ type: "word", value: word });
      word = null;
    }
  };
  const substitution = (bodyStart, bodyEnd, resume) => {
    nested.push(text.slice(bodyStart, bodyEnd));
    append("$()");
    index = resume;
  };

  while (index < text.length) {
    const char = text[index];
    if (text.startsWith("\\\n", index)) {
      // A line continuation disappears, as in the shell.
      index += 2;
    } else if (char === "\\") {
      append(text[index + 1] ?? "");
      index += 2;
    } else if (char === "'") {
      const end = text.indexOf("'", index + 1);
      const stop = end === -1 ? text.length : end;
      append(text.slice(index + 1, stop));
      index = stop + 1;
    } else if (char === '"') {
      index += 1;
      append("");
      while (index < text.length && text[index] !== '"') {
        if (text.startsWith("\\\n", index)) {
          index += 2;
        } else if (text[index] === "\\") {
          append(text[index + 1] ?? "");
          index += 2;
        } else if (text.startsWith("$(", index)) {
          const end = closingParen(text, index + 2);
          substitution(index + 2, end, end + 1);
        } else if (text[index] === "`") {
          const end = text.indexOf("`", index + 1);
          const stop = end === -1 ? text.length : end;
          substitution(index + 1, stop, stop + 1);
        } else {
          append(text[index]);
          index += 1;
        }
      }
      index += 1;
    } else if (text.startsWith("$(", index)) {
      const end = closingParen(text, index + 2);
      substitution(index + 2, end, end + 1);
    } else if (char === "`") {
      const end = text.indexOf("`", index + 1);
      const stop = end === -1 ? text.length : end;
      substitution(index + 1, stop, stop + 1);
    } else if (char === " " || char === "\t") {
      flush();
      index += 1;
    } else if (char === "#" && word === null) {
      const end = text.indexOf("\n", index);
      index = end === -1 ? text.length : end;
    } else {
      const redirection = redirectionOperators.find((operator) =>
        text.startsWith(operator, index),
      );
      const control = controlOperators.find((operator) =>
        text.startsWith(operator, index),
      );
      if (redirection) {
        // A file descriptor number such as the 2 in `2>&1` is not a word.
        if (word !== null && /^\d+$/.test(word)) {
          word = null;
        }
        flush();
        tokens.push({ type: "redirection", value: redirection });
        index += redirection.length;
      } else if (control) {
        flush();
        tokens.push({ type: "operator", value: control });
        index += control.length;
      } else {
        append(char);
        index += 1;
      }
    }
  }
  flush();
  return tokens;
}

// Groups tokens into simple commands (arrays of words), tracking where a
// command can start: after a control operator, a reserved word, an
// assignment, a function header (`f()`, `function f`), or a case pattern.
// Redirection targets are dropped.
function simpleCommands(tokens) {
  const commands = [];
  const caseStates = [];
  let current = null;
  let expectCommand = true;
  let index = 0;
  const inCasePattern = () => caseStates.at(-1) === "pattern";

  while (index < tokens.length) {
    const token = tokens[index];
    const next = tokens[index + 1];
    if (token.type === "redirection") {
      index += next?.type === "word" ? 2 : 1;
      continue;
    }
    if (token.type === "operator") {
      if ([";;", ";&", ";;&"].includes(token.value) && caseStates.length > 0) {
        caseStates[caseStates.length - 1] = "pattern";
      } else if (token.value === ")" && inCasePattern()) {
        caseStates[caseStates.length - 1] = "body";
      }
      current = null;
      expectCommand = true;
      index += 1;
      continue;
    }

    const word = token.value;
    if (!expectCommand) {
      current.push(word);
    } else if (inCasePattern()) {
      if (word === "esac") {
        caseStates.pop();
      }
    } else if (word === "case") {
      // Skip `case WORD in`; patterns follow.
      while (
        index < tokens.length &&
        !(tokens[index].type === "word" && tokens[index].value === "in")
      ) {
        index += 1;
      }
      caseStates.push("pattern");
    } else if (reservedWords.has(word)) {
      if (word === "esac") {
        caseStates.pop();
      }
    } else if (word === "function") {
      index += 1;
    } else if (
      next?.type === "operator" &&
      next.value === "(" &&
      tokens[index + 2]?.value === ")"
    ) {
      index += 2;
    } else if (!/^[A-Za-z_][A-Za-z0-9_]*=/.test(word)) {
      current = [word];
      commands.push(current);
      expectCommand = false;
    }
    index += 1;
  }
  return commands;
}

// Resolves the program a simple command runs, looking past environment
// assignments, wrappers such as `sudo` and `env`, and `bash -c` indirection.
function checkCommand(words) {
  let index = 0;
  while (index < words.length) {
    const token = words[index];
    if (/^[A-Za-z_][A-Za-z0-9_]*=/.test(token)) {
      index += 1;
      continue;
    }
    const name = path.basename(token);
    if (wrapperCommands.has(name)) {
      const next = words.findIndex(
        (candidate, position) =>
          position > index && programsOfInterest.has(path.basename(candidate)),
      );
      if (next === -1) {
        return;
      }
      index = next;
      continue;
    }
    if (shellCommands.has(name)) {
      const flagIndex = words.findIndex(
        (candidate, position) =>
          position > index && /^-[A-Za-z]*c[A-Za-z]*$/.test(candidate),
      );
      if (flagIndex !== -1 && words[flagIndex + 1] !== undefined) {
        checkScript(words[flagIndex + 1]);
      }
      return;
    }
    if (name === "npx") {
      block(
        "Blocked by npm-guard.mjs: agents do not run npx on this machine. Use `pnpm dlx <package>` for a one-off package, or `pnpm exec <bin>` for a project dependency.",
      );
    }
    if (name === "npm") {
      const subcommand = blockedNpmSubcommand(words.slice(index + 1));
      if (subcommand !== undefined) {
        block(
          `Blocked by npm-guard.mjs: \`npm ${subcommand}\` installs, changes, or runs packages, and agents use pnpm on this machine. Use the pnpm equivalent, such as pnpm install, pnpm add, pnpm remove, pnpm update, pnpm dlx, or pnpm exec.`,
        );
      }
    }
    return;
  }
}

function checkScript(text) {
  const nested = [];
  for (const words of simpleCommands(lex(text, nested))) {
    checkCommand(words);
  }
  for (const body of nested) {
    checkScript(body);
  }
}

checkScript(command);

process.exit(0);
