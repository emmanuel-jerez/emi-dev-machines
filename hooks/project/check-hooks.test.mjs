// Run with: node --test hooks/project/*.test.mjs
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import {
  chmodSync,
  existsSync,
  mkdirSync,
  mkdtempSync,
  rmSync,
  statSync,
  utimesSync,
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
  const result = spawnSync(path.join(project, "hooks", "project", name), {
    input: JSON.stringify(payload),
    encoding: "utf8",
    env: { ...process.env, TMPDIR: state },
  });
  return { status: result.status, stdout: result.stdout, stderr: result.stderr };
}

const start = (session = "s1") => runHook("check-baseline.sh", { session_id: session });
const stop = (active, session = "s1") =>
  runHook("check-on-stop.sh", { session_id: session, stop_hook_active: active });

beforeEach(() => {
  project = mkdtempSync(path.join(tmpdir(), "check-hooks-project-"));
  state = mkdtempSync(path.join(tmpdir(), "check-hooks-state-"));
  mkdirSync(path.join(project, "scripts"));
  mkdirSync(path.join(project, "hooks"));
  symlinkSync(hooksDir, path.join(project, "hooks", "project"));
});

afterEach(() => {
  rmSync(project, { recursive: true, force: true });
  rmSync(state, { recursive: true, force: true });
});

describe("check-on-stop", () => {
  test("lets the agent stop when the check passes", () => {
    setCheck(true);
    start();
    assert.equal(stop(false).status, 0);
  });

  test("sends the agent back when this session broke a passing check", () => {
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
    const { status, stdout } = stop(true);
    assert.equal(status, 0);
    assert.match(JSON.parse(stdout).systemMessage, /still fails after 3 attempts/);
  });

  test("starts counting again at the next user turn", () => {
    setCheck(true);
    start();
    setCheck(false);
    stop(false);
    stop(true);
    assert.match(stop(false).stderr, /attempt 1 of 3/);
  });

  // Guards B0016: the Stop gate blocks only on failures the session caused.
  test("stays quiet when the check already failed at session start", () => {
    setCheck(false);
    start();
    assert.equal(stop(false).status, 0);
  });

  test("lets the agent stop when no session baseline was recorded", () => {
    setCheck(false);
    assert.equal(stop(false).status, 0);
  });

  // Covers part of B0015: a resumed or compacted session keeps its first
  // baseline. Nothing tests that no SessionEnd hook deletes it.
  test("keeps the first baseline across resume and compaction", () => {
    setCheck(true);
    start();
    setCheck(false);
    start();
    assert.equal(stop(false).status, 2);
  });

  test("prunes state files older than a week when a session starts", () => {
    const old = path.join(state, "claude-check-baseline-old");
    writeFileSync(old, "pass\n");
    const eightDaysAgo = Date.now() / 1000 - 8 * 24 * 60 * 60;
    utimesSync(old, eightDaysAgo, eightDaysAgo);
    setCheck(true);
    start();
    assert.equal(existsSync(old), false);
    assert.equal(existsSync(path.join(state, "claude-check-baseline-s1")), true);
  });

  // Guards B0023: a failing baseline's age is refreshed at each stop too.
  test("refreshes the baseline's age at each stop so a long session keeps it", () => {
    setCheck(false);
    start();
    const baseline = path.join(state, "claude-check-baseline-s1");
    const sixDaysAgo = Date.now() / 1000 - 6 * 24 * 60 * 60;
    utimesSync(baseline, sixDaysAgo, sixDaysAgo);
    stop(false);
    assert.ok(Date.now() - statSync(baseline).mtimeMs < 60 * 1000);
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
