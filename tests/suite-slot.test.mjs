// Tests for bin/suite-slot, through its command line only. Covers D0037 and parts of B0030 and B0031.
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import { chmodSync, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { after, before, beforeEach, describe, test } from 'node:test';
import { setTimeout as sleep } from 'node:timers/promises';

const slot = path.resolve(import.meta.dirname, '../bin/suite-slot');
const hasPerl = spawnSync('perl', ['-e', '1']).status === 0;
const hasFlock = spawnSync('sh', ['-c', 'command -v flock']).status === 0;

/** A PATH with everything the script needs except flock, as on macOS. */
function pathWithoutFlock(root) {
  const bin = path.join(root, 'bin');
  mkdirSync(bin, { recursive: true });
  for (const name of ['bash', 'sh', 'id', 'mkdir', 'date', 'sleep', 'cat', 'echo', 'mv', 'rm', 'true', 'perl', 'env']) {
    const found = process.env.PATH.split(':').map((dir) => path.join(dir, name)).find((file) => existsSync(file));
    if (found && !existsSync(path.join(bin, name))) symlinkSync(found, path.join(bin, name));
  }
  return bin;
}

const variants = [
  { name: 'flock', skip: !hasFlock, env: () => ({}) },
  { name: 'perl, as on macOS', skip: !hasPerl, env: (root) => ({ PATH: pathWithoutFlock(root) }) }
];

describe('each way to lock', { concurrency: true }, () => {
  for (const variant of variants) {
    describe(`suite-slot with ${variant.name}`, { skip: variant.skip, concurrency: 1 }, () => {
      let root = '';
      let env = {};
      const children = [];
      before(() => {
        root = mkdtempSync(path.join(tmpdir(), 'suite-slot-'));
      });
      beforeEach(() => {
        const dir = mkdtempSync(path.join(root, 'slot-'));
        chmodSync(dir, 0o700);
        env = { ...process.env, ...variant.env(root), SUITE_SLOT_DIR: dir };
        delete env.SUITE_SLOT_TOKEN;
      });
      after(() => {
        // A failed assertion leaves its holder running.
        for (const child of children) child.kill('SIGKILL');
        rmSync(root, { recursive: true, force: true });
      });

      const run = (args, options = {}) =>
        spawnSync(slot, args, { env, encoding: 'utf8', timeout: 20_000, ...options });

      function start(args, options = {}) {
        const child = spawn(slot, args, { env, ...options });
        children.push(child);
        const result = { child, out: '', err: '' };
        child.stdout.on('data', (chunk) => (result.out += chunk));
        child.stderr.on('data', (chunk) => (result.err += chunk));
        result.done = new Promise((resolve) => child.on('close', (status, signal) => resolve({ status, signal })));
        return result;
      }
      async function until(check) {
        for (let tries = 0; tries < 400; tries += 1) {
          if (check()) return;
          await sleep(25);
        }
        assert.fail('condition not reached');
      }

      test('passes arguments, input, output, and the exit status through', () => {
        const result = run(['sh', '-c', 'cat; echo "$1"; echo oops >&2; exit 7', 'x', 'two words'], { input: 'in ' });
        assert.equal(result.status, 7);
        assert.equal(result.stdout, 'in two words\n');
        assert.equal(result.stderr, 'oops\n');
      });

      test('never runs two commands at once', async () => {
        const log = path.join(env.SUITE_SLOT_DIR, 'log');
        const job = `echo start >> ${log}; sleep 0.1; echo end >> ${log}`;
        const jobs = Array.from({ length: 6 }, () => start(['sh', '-c', job]));
        for (const { done } of jobs) assert.equal((await done).status, 0);
        assert.equal(readFileSync(log, 'utf8'), 'start\nend\n'.repeat(6));
      });

      test('loses no command in a crowd of short ones', async () => {
        const jobs = Array.from({ length: 60 }, () => start(['true']));
        for (const { done, err } of jobs) assert.equal((await done).status, 0, err);
      });

      for (const [name, text] of [['empty', ''], ['half-written', '12.34']]) {
        test(`runs its command when the holder file is ${name}`, async () => {
          const first = start(['sh', '-c', 'echo up; read -r _']);
          await until(() => first.out === 'up\n');
          writeFileSync(path.join(env.SUITE_SLOT_DIR, 'holder'), text);
          const second = start(['echo', 'ran']);
          await until(() => second.err !== '');
          first.child.stdin.end('\n');
          assert.equal((await second.done).status, 0);
          assert.equal(second.out, 'ran\n');
        });
      }

      test('runs without the slot when it cannot say who holds it', () => {
        mkdirSync(path.join(env.SUITE_SLOT_DIR, 'holder'));
        const result = run([slot, 'echo', 'ran']);
        assert.equal(result.stdout, 'ran\n');
        assert.match(result.stderr, /cannot write .*running without the slot/);
      });

      test('runs its command when standard error is closed', async () => {
        const first = start(['sh', '-c', 'echo up; read -r _']);
        await until(() => first.out === 'up\n');
        const second = spawn('sh', ['-c', `exec ${slot} echo ran 2>&-`], { env });
        children.push(second);
        let out = '';
        second.stdout.on('data', (chunk) => (out += chunk));
        const done = new Promise((resolve) => second.on('close', resolve));
        await sleep(200);
        first.child.stdin.end('\n');
        assert.equal(await done, 0);
        assert.equal(out, 'ran\n');
      });

      test('says which directory it waits for, and not the command', async () => {
        const first = start(['sh', '-c', 'echo up; read -r _', 'sh', '--token=hidden'], { cwd: root });
        await until(() => first.out === 'up\n');
        const second = start(['true']);
        await until(() => second.err !== '');
        assert.match(second.err, /waited 0s for the full suite running in .*suite-slot-/);
        assert.doesNotMatch(second.err, /hidden/);
        first.child.stdin.end('\n');
        assert.equal((await second.done).status, 0);
      });

      for (const signal of ['SIGTERM', 'SIGKILL']) {
        test(`frees the slot when its holder gets ${signal}`, async () => {
          const first = start(['sh', '-c', 'echo up; exec sleep 60']);
          await until(() => first.out === 'up\n');
          const second = start(['echo', 'ran']);
          await until(() => second.err !== '');
          first.child.kill(signal);
          assert.equal((await first.done).signal, signal);
          assert.equal((await second.done).status, 0);
          assert.equal(second.out, 'ran\n');
        });
      }

      test('a waiter that is killed does not keep the slot', async () => {
        const first = start(['sh', '-c', 'echo up; read -r _']);
        await until(() => first.out === 'up\n');
        const second = start(['echo', 'never']);
        await until(() => second.err !== '');
        second.child.kill('SIGKILL');
        first.child.stdin.end('\n');
        await first.done;
        assert.equal(run(['echo', 'next']).stdout, 'next\n');
        assert.equal(second.out, '');
      });

      for (const signal of ['SIGINT', 'SIGTERM', 'SIGKILL']) {
        test(`a waiter that gets ${signal} ends and leaves nothing holding its output`, async () => {
          const first = start(['sh', '-c', 'echo up; read -r _']);
          await until(() => first.out === 'up\n');
          const second = start(['echo', 'never']);
          await until(() => second.err !== '');
          second.child.kill(signal);
          // `close` waits for every process that holds the output, unlike `exit`.
          const late = sleep(5000, 'late', { ref: false });
          assert.notEqual(await Promise.race([second.done, late]), 'late');
          assert.equal(second.out, '');
          first.child.stdin.end('\n');
          await first.done;
        });
      }

      test('a nested call runs at once', () => {
        const result = run([slot, 'sh', '-c', `${slot} echo inner`]);
        assert.equal(result.stdout, 'inner\n');
        assert.equal(result.stderr, '');
      });

      test('a holder whose own process runs suite-slot again never frees the slot', async () => {
        const log = path.join(env.SUITE_SLOT_DIR, 'log');
        const inner = `echo start >> ${log}; sleep 0.02; echo end >> ${log}`;
        const job = `exec ${slot} sh -c '${inner}'`;
        const jobs = Array.from({ length: 24 }, () => start(['bash', '-c', job]));
        for (const { done } of jobs) assert.equal((await done).status, 0);
        assert.equal(readFileSync(log, 'utf8'), 'start\nend\n'.repeat(24));
      });

      test('a holder keeps the lock while its own process runs suite-slot again', async () => {
        // The inner call holds still, and the lock must stay held beneath it.
        const held = path.join(env.SUITE_SLOT_DIR, 'lock');
        const first = start(['bash', '-c', `exec ${slot} sh -c 'echo up; read -r _'`]);
        await until(() => first.out === 'up\n');
        const fds = spawnSync('sh', ['-c', `ls -l /proc/${first.child.pid}/fd 2>/dev/null`], { encoding: 'utf8' }).stdout;
        if (fds) assert.equal(fds.split('\n').filter((line) => line.endsWith(held)).length, 1);
        const second = start(['echo', 'ran']);
        await until(() => second.err !== '');
        assert.equal(second.out, '');
        first.child.stdin.end('\n');
        assert.equal((await second.done).status, 0);
      });

      test('a process that outlives its holder waits like any other', async () => {
        // Node marks the lock's descriptor close-on-exec, so only the token lives on.
        const go = path.join(env.SUITE_SLOT_DIR, 'go');
        const leftover = `while [ ! -e ${go} ]; do [ -d ${env.SUITE_SLOT_DIR} ] || exit; sleep 0.05; done; ${slot} echo late > ${go}.out 2> ${go}.err`;
        const script = `require('child_process').spawn('sh', ['-c', ${JSON.stringify(leftover)}], { detached: true, stdio: 'ignore' }).unref()`;
        assert.equal(run([process.execPath, '-e', script]).status, 0);
        const second = start(['sh', '-c', 'echo up; read -r _']);
        await until(() => second.out === 'up\n');
        writeFileSync(go, '');
        await until(() => existsSync(`${go}.err`) && readFileSync(`${go}.err`, 'utf8') !== '');
        assert.equal(readFileSync(`${go}.out`, 'utf8'), '');
        second.child.stdin.end('\n');
        await until(() => readFileSync(`${go}.out`, 'utf8') === 'late\n');
      });

      test('an inherited token from an earlier holder does not skip the wait', async () => {
        const first = start(['sh', '-c', 'echo up; read -r _']);
        await until(() => first.out === 'up\n');
        const second = start(['true'], { env: { ...env, SUITE_SLOT_TOKEN: '1' } });
        await until(() => second.err !== '');
        first.child.stdin.end('\n');
        assert.equal((await second.done).status, 0);
      });

      test('runs without the slot when its directory cannot be trusted or used', () => {
        const target = mkdtempSync(path.join(root, 'target-'));
        const link = path.join(root, `link-${path.basename(target)}`);
        symlinkSync(target, link);
        const file = path.join(target, 'file');
        writeFileSync(file, '');
        for (const dir of [link, file]) {
          const result = run([slot, 'echo', 'ran'], { env: { ...env, SUITE_SLOT_DIR: dir } });
          assert.equal(result.stdout, 'ran\n');
          assert.match(result.stderr, /running without the slot/);
        }
      });

      test('without a command it explains itself', () => {
        assert.equal(run([]).status, 2);
        assert.equal(run(['--help']).status, 0);
        assert.match(run(['--help']).stderr, /Usage: suite-slot/);
        assert.equal(spawnSync('sh', ['-c', `exec ${slot} --help 2>&-`], { env }).status, 0);
      });
    });
  }
});

test('when locking itself fails it runs the command and says so', () => {
  const root = mkdtempSync(path.join(tmpdir(), 'suite-slot-'));
  const bin = pathWithoutFlock(root);
  writeFileSync(path.join(bin, 'flock'), '#!/bin/sh\nexit 71\n', { mode: 0o755 });
  const result = spawnSync(slot, ['echo', 'ran'], {
    env: { PATH: bin, SUITE_SLOT_DIR: path.join(root, 'slot') },
    encoding: 'utf8',
    timeout: 10_000
  });
  rmSync(root, { recursive: true, force: true });
  assert.equal(result.stdout, 'ran\n');
  assert.match(result.stderr, /locking does not work here/);
});

test('perl stays quiet about a locale it lacks', () => {
  const root = mkdtempSync(path.join(tmpdir(), 'suite-slot-'));
  const result = spawnSync(slot, ['echo', 'ran'], {
    env: { PATH: pathWithoutFlock(root), SUITE_SLOT_DIR: path.join(root, 'slot'), LC_ALL: 'xx_YY.UTF-8' },
    encoding: 'utf8'
  });
  rmSync(root, { recursive: true, force: true });
  assert.equal(result.stdout, 'ran\n');
  assert.doesNotMatch(result.stderr, /perl/);
});

test('without flock or perl it runs the command and says so', () => {
  const root = mkdtempSync(path.join(tmpdir(), 'suite-slot-'));
  const bin = pathWithoutFlock(root);
  rmSync(path.join(bin, 'perl'), { force: true });
  const result = spawnSync(slot, ['echo', 'ran'], {
    env: { PATH: bin, SUITE_SLOT_DIR: path.join(root, 'slot') },
    encoding: 'utf8'
  });
  rmSync(root, { recursive: true, force: true });
  assert.equal(result.stdout, 'ran\n');
  assert.match(result.stderr, /found neither flock nor perl/);
});
