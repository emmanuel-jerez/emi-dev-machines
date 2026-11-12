// Run with: node --test .claude/hooks/*.test.mjs
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import {
  chmodSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  rmSync,
  symlinkSync,
  writeFileSync,
} from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { afterEach, beforeEach, describe, test } from "node:test";
import { fileURLToPath, URL } from "node:url";

const hooksDir = path.dirname(fileURLToPath(new URL(import.meta.url)));

let project = "";
let state = "";

// A stand-in project whose scripts/check.sh passes or fails on demand.
function setCheck(passes) {
  writeFileSync(
    path.join(project, "scripts", "check.sh"),
    `#!/usr/bin/env bash\n${passes ? "exit 0" : 'echo "check failed: broken"; exit 1'}\n`,
  );
  chmodSync(path.join(project, "scripts", "check.sh"), 0o755);
}

function runHook(name, payload) {
  const result = spawnSync(path.join(hooksDir, name), {
    input: JSON.stringify(payload),
    encoding: "utf8",
    env: { ...process.env, CLAUDE_PROJECT_DIR: project, TMPDIR: state },
  });
  return { status: result.status, stderr: result.stderr };
}

const start = (session = "s1") => runHook("check-baseline.sh", { session_id: session });
const end = (session = "s1") =>
  spawnSync(path.join(hooksDir, "check-baseline.sh"), ["--end"], {
    input: JSON.stringify({ session_id: session }),
    env: { ...process.env, CLAUDE_PROJECT_DIR: project, TMPDIR: state },
  }).status;
const stop = (active, session = "s1") =>
  runHook("check-on-stop.sh", { session_id: session, stop_hook_active: active });

beforeEach(() => {
  project = mkdtempSync(path.join(tmpdir(), "check-hooks-project-"));
  state = mkdtempSync(path.join(tmpdir(), "check-hooks-state-"));
  mkdirSync(path.join(project, "scripts"));
  mkdirSync(path.join(project, ".claude"));
  symlinkSync(hooksDir, path.join(project, ".claude", "hooks"));
});

afterEach(() => {
  rmSync(project, { recursive: true, force: true });
  rmSync(state, { recursive: true, force: true });
});

describe("check-on-stop", () => {
  test("lets Claude stop when the check passes", () => {
    setCheck(true);
    start();
    assert.equal(stop(false).status, 0);
  });

  test("sends Claude back when this session broke a passing check", () => {
    setCheck(true);
    start();
    setCheck(false);
    const { status, stderr } = stop(false);
    assert.equal(status, 2);
    assert.match(stderr, /attempt 1 of 3/);
    assert.match(stderr, /check failed: broken/);
  });

  test("gives up with a non-blocking notice after three failed attempts", () => {
    setCheck(true);
    start();
    setCheck(false);
    assert.equal(stop(false).status, 2);
    assert.equal(stop(true).status, 2);
    const { status, stderr } = stop(true);
    assert.equal(status, 1);
    assert.match(stderr, /still fails after 3 attempts/);
  });

  test("starts counting again at the next user turn", () => {
    setCheck(true);
    start();
    setCheck(false);
    stop(false);
    stop(true);
    assert.match(stop(false).stderr, /attempt 1 of 3/);
  });

  test("stays quiet when the check already failed at session start", () => {
    setCheck(false);
    start();
    assert.equal(stop(false).status, 0);
  });

  test("keeps the first baseline when SessionStart fires again on resume or compaction", () => {
    setCheck(true);
    start();
    setCheck(false);
    start();
    assert.equal(stop(false).status, 2);
  });

  test("removes the session's state when the session ends", () => {
    setCheck(true);
    start();
    setCheck(false);
    stop(false);
    assert.equal(end(), 0);
    assert.equal(existsSync(path.join(state, "claude-check-baseline-s1")), false);
    assert.equal(existsSync(path.join(state, "claude-check-on-stop-s1")), false);
  });

  test("keeps sessions separate", () => {
    setCheck(false);
    start("broken-at-start");
    setCheck(true);
    start("clean-at-start");
    setCheck(false);
    assert.equal(stop(false, "broken-at-start").status, 0);
    assert.equal(stop(false, "clean-at-start").status, 2);
  });
});
