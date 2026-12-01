// Run with: node --test hooks/*.test.mjs
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { describe, test } from "node:test";
import { fileURLToPath, URL } from "node:url";

const hookPath = fileURLToPath(new URL("./npm-guard.mjs", import.meta.url));

function runGuard(payload) {
  const result = spawnSync("node", [hookPath], {
    input: typeof payload === "string" ? payload : JSON.stringify(payload),
    encoding: "utf8",
  });
  return { status: result.status, stderr: result.stderr };
}

function bashPayload(command) {
  return { tool_name: "Bash", cwd: "/tmp", tool_input: { command } };
}

describe("npm-guard blocks package-changing npm commands", () => {
  for (const command of [
    "npm install",
    "npm i lodash",
    "npm add lodash",
    "npm ci",
    "npm update",
    "npm uninstall lodash",
    "npm link",
    "npm exec -- vite",
    "npm init vite",
    "npm create vite@latest",
    "npm rebuild",
    "npm --prefix app install",
    "npm -g install @openai/codex",
    "/usr/bin/npm install",
    "sudo npm install -g corepack",
    "sudo -E npm i",
    "env npm ci",
    "command npm install",
    "CI=1 npm ci",
    "cd app && npm install",
    "true; npm i",
    "(npm install)",
    'bash -lc "npm install foo"',
    "sh -c 'npm ci'",
    "sleep 1 & npm install",
    "xargs npm install",
    "timeout 60 npm ci",
    "suite-slot npm ci",
    "sudo -u root npm install",
    "nice -n 10 npm ci",
    "npm --omit dev install",
    "npm --loglevel=warn ci",
    "npm audit fix",
    "npm audit fix --force",
    "if [ -f package-lock.json ]; then npm ci; fi",
    "for dir in app; do npm install; done",
    "while true; do npm i; done",
    "if true; then :; else npm install; fi",
    "! npm install",
    "npm --prefix test install",
    "npm -w test install",
    "npm --prefix=test install",
    "case x in a) npm i;; esac",
    'case "$x" in *) npm ci ;; esac',
    "case x in a) true;; b) npm install;; esac",
    "case x in a|b) npm ci;; esac",
    "f() { npm i; }",
    "function f { npm install; }",
    "case x in (a) npm i;; esac",
    "case x in a)npm i;; esac",
    "case x in a ) npm i;; esac",
    "npm ci>/dev/null",
    "npm install 2>&1 | tail",
    'git commit -m "$(date) npm install note" && npm ci',
    "cd app && \\\n  npm ci",
    "FOO=1 \\\n  npm install",
    'bash -c "cd app && \\\n npm ci"',
  ]) {
    test(`blocks ${command}`, () => {
      const { status, stderr } = runGuard(bashPayload(command));
      assert.equal(status, 2);
      assert.match(stderr, /Blocked by npm-guard\.mjs: `npm /);
    });
  }
});

describe("npm-guard blocks npx", () => {
  for (const command of [
    "npx create-vite",
    "npx --yes prettier .",
    "/usr/bin/npx tsc",
    "echo $(npx foo)",
    "echo `npx foo`",
    "cd app && npx vitest",
    "for f in a; do npx foo; done",
    "echo $(npx)",
    "CI=1 \\\n  npx playwright test",
    'echo "$(npx foo)"',
    "x=$(npx foo)",
    "sleep 1 & npx foo",
    "timeout 60 npx foo",
    "sudo -u root npx foo",
  ]) {
    test(`blocks ${command}`, () => {
      const { status, stderr } = runGuard(bashPayload(command));
      assert.equal(status, 2);
      assert.match(stderr, /pnpm dlx/);
    });
  }
});

describe("npm-guard allows everything else", () => {
  for (const command of [
    "npm",
    "npm -v",
    "npm --version",
    "npm view lodash version",
    "npm ls",
    "npm run build",
    "npm test",
    "npm config get registry",
    "npm --prefix app run build",
    "npm run install",
    "npm test -- --ci",
    "npm view lodash dist-tags",
    "npm --prefix app test",
    "npm --prefix test run build",
    "if [ -f package.json ]; then npm run build; fi",
    "case x in a) npm run build;; esac",
    "f() { npm test; }",
    "grep -rn 'npm\\|npx' skills",
    'rg "yarn|npx" .',
    'git commit -m "fix; npm install"',
    'git commit -m "$(date) npm install note"',
    "echo '$(npx foo)'",
    "timeout 60 grep -rn \"npm install\" .",
    "npm run build 2>&1 | tee build.log",
    "npm audit",
    "npm audit --json",
    "timeout 60 pnpm install",
    "suite-slot pnpm verify",
    "suite-slot npm test",
    "sudo -u root ls",
    "sleep 1 & wait",
    "pnpm install --frozen-lockfile",
    "pnpm add -D vitest",
    "pnpm dlx ctx7@latest docs react hooks",
    "pnpm exec vitest",
    'git commit -m "replace npm install with pnpm"',
    "echo npx is blocked",
    "grep -rn npm README.md",
    "bash -n scripts/check.sh",
  ]) {
    test(`allows ${command}`, () => {
      assert.equal(runGuard(bashPayload(command)).status, 0);
    });
  }

  test("ignores non-Bash tools", () => {
    assert.equal(
      runGuard({ tool_name: "Read", tool_input: { file_path: "npx" } }).status,
      0,
    );
  });

  test("ignores malformed payloads", () => {
    assert.equal(runGuard("not json").status, 0);
    assert.equal(runGuard({ tool_name: "Bash", tool_input: {} }).status, 0);
  });
});
