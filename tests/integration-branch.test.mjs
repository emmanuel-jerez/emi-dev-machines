// Tests for skills/git-proceed/scripts/integration-branch.mjs, through its
// command line, against a local bare repository standing in for GitHub and a
// stand-in gh-agent that keeps pull requests in a JSON file.
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { chmodSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { afterEach, test } from 'node:test';

const tool = path.resolve(import.meta.dirname, '../skills/git-proceed/scripts/integration-branch.mjs');
const made = [];
afterEach(() => {
  while (made.length > 0) rmSync(made.pop(), { recursive: true, force: true });
});

const IDENTITY = {
  GIT_AUTHOR_NAME: 'Agent',
  GIT_AUTHOR_EMAIL: 'agent@example.com',
  GIT_COMMITTER_NAME: 'Agent',
  GIT_COMMITTER_EMAIL: 'agent@example.com',
  GIT_CONFIG_NOSYSTEM: '1'
};

// The stand-in gh-agent. GitHub's behavior it copies: squash merges write one
// commit titled "<title> (#N)"; a pull request records its head commit when it
// merges; `pr create` returns the open pull request for a head that has one.
const STUB = String.raw`#!/usr/bin/env node
const { readFileSync, writeFileSync } = require('node:fs');
const { spawnSync } = require('node:child_process');
const file = process.env.GH_STUB_STATE;
const state = JSON.parse(readFileSync(file, 'utf8'));
const save = () => writeFileSync(file, JSON.stringify(state, null, 2));
const out = (value) => { process.stdout.write(JSON.stringify(value)); process.exit(0); };
const fail = (message, code = 1) => { process.stderr.write(message + '\n'); process.exit(code); };
const bare = (...args) => {
  const result = spawnSync('git', ['-C', state.bare, ...args], { encoding: 'utf8' });
  return { status: result.status, out: result.stdout.trim() };
};
const args = process.argv.slice(2).filter((arg) => arg !== '--json');
const flag = (name) => { const i = args.indexOf(name); return i >= 0 ? args[i + 1] : undefined; };
const tip = (ref) => bare('rev-parse', 'refs/heads/' + ref).out;
const full = (pr) => {
  const head = pr.merged || pr.state === 'closed' ? pr.headSha : tip(pr.head);
  let mergeable = null;
  if (pr.state === 'open') mergeable = bare('merge-tree', '--write-tree', 'refs/heads/' + pr.base, 'refs/heads/' + pr.head).status === 0;
  return {
    number: pr.number, title: pr.title, body: pr.body, state: pr.state, draft: false, merged: !!pr.merged,
    mergeable, html_url: 'https://example.test/pull/' + pr.number,
    head: { ref: pr.head, sha: head, repo: { full_name: 'me/repo' } },
    base: { ref: pr.base, sha: tip(pr.base), repo: { full_name: 'me/repo' } }
  };
};
const find = (n) => state.pulls.find((pr) => pr.number === Number(n)) || fail('no pull request #' + n);
const [group, command, target] = args;
if (group === 'repo' && command === 'view') {
  out({ repo: { full_name: 'me/repo', default_branch: 'main', allow_squash_merge: state.squash }, writable_by_agent: true });
}
if (group !== 'pr') fail('unknown command');
if (command === 'list') {
  const want = flag('-s') || 'open';
  out(state.pulls.filter((pr) => want === 'all' || pr.state === want).reverse()
    .map((pr) => ({ number: pr.number, title: pr.title, url: '', state: pr.state, draft: false })));
}
if (command === 'view') {
  const pr = find(target);
  const value = { pull_request: full(pr) };
  if (args.includes('--comments')) value.comments = pr.comments.length ? pr.comments : null;
  out(value);
}
if (command === 'create') {
  const head = flag('--head');
  const existing = state.pulls.find((pr) => pr.head === head && pr.state === 'open');
  if (existing) out({ created: false, pull_request: { number: existing.number } });
  if (bare('rev-parse', '--verify', 'refs/heads/' + head).status !== 0) fail('branch is not on GitHub');
  const pr = { number: state.next++, title: flag('--title'), body: readFileSync(flag('--body-file'), 'utf8'),
    head, base: flag('--base') || 'main', state: 'open', comments: [] };
  state.pulls.push(pr); save();
  out({ created: true, pull_request: { number: pr.number } });
}
if (command === 'edit') {
  const pr = find(target);
  if ((state.failEdits || []).includes(pr.number)) fail('HTTP 502 from GitHub');
  if ((state.refuseEdits || []).includes(pr.number)) fail('denied: pr_edit is not allowed here', 3);
  if (flag('--base')) pr.base = flag('--base');
  if (flag('--title')) pr.title = flag('--title');
  if (flag('--body-file')) pr.body = readFileSync(flag('--body-file'), 'utf8');
  save(); out({ number: pr.number });
}
if (command === 'comment') {
  const pr = find(target);
  if ((state.failComments || []).includes(pr.number)) fail('HTTP 502 from GitHub');
  pr.comments.push({ id: pr.comments.length + 1, user: { login: 'me' }, body: flag('--body'), created_at: '', html_url: '' });
  save(); out({});
}
if (command === 'checks') out({ number: Number(target), overall: 'none', checks: null });
if (command === 'merge') {
  const pr = find(target);
  if (pr.base === 'main') fail('denied: main is never a merge base', 3);
  if (flag('--method') !== 'squash') fail('only squash is allowed');
  const tree = bare('merge-tree', '--write-tree', 'refs/heads/' + pr.base, 'refs/heads/' + pr.head);
  if (tree.status !== 0) fail('Pull Request is not mergeable');
  pr.headSha = tip(pr.head);
  // The person merges the integration pull request just before or just after this merge lands.
  const integration = state.pulls.find((other) => other.title.startsWith('Integration: ') && other.state === 'open');
  const ownerMerges = () => {
    integration.headSha = tip(integration.head); integration.state = 'closed'; integration.merged = true;
    bare('update-ref', 'refs/pull/' + integration.number + '/head', integration.headSha);
  };
  if (state.ownerMergesIntegration === 'before') ownerMerges();
  const sha = bare('commit-tree', tree.out.split('\n')[0], '-p', 'refs/heads/' + pr.base, '-m', pr.title + ' (#' + pr.number + ')').out;
  bare('update-ref', 'refs/heads/' + pr.base, sha);
  pr.state = 'closed'; pr.merged = true;
  if (state.ownerMergesIntegration === 'after') ownerMerges();
  save(); out({ number: pr.number, base: pr.base, method: 'squash', sha, merged: true, url: '' });
}
fail('unknown command');
`;

function sh(cwd, command, ...args) {
  return execFileSync(command, args, { cwd, encoding: 'utf8', env: { ...process.env, ...IDENTITY } }).trim();
}

function setup({ squash = true } = {}) {
  const root = mkdtempSync(path.join(tmpdir(), 'integration-branch-'));
  made.push(root);
  const bare = path.join(root, 'origin.git');
  sh(root, 'git', 'init', '--quiet', '--bare', '--initial-branch=main', bare);
  const seed = path.join(root, 'seed');
  sh(root, 'git', 'clone', '--quiet', bare, seed);
  writeFileSync(path.join(seed, 'notes.txt'), 'one\ntwo\nthree\n');
  sh(seed, 'git', 'add', '.');
  sh(seed, 'git', 'commit', '--quiet', '-m', 'Start');
  sh(seed, 'git', 'push', '--quiet', 'origin', 'HEAD:main');
  const bin = path.join(root, 'bin');
  mkdirSync(bin);
  writeFileSync(path.join(bin, 'gh-agent'), STUB);
  chmodSync(path.join(bin, 'gh-agent'), 0o755);
  const stateFile = path.join(root, 'state.json');
  writeFileSync(stateFile, JSON.stringify({ bare, squash, next: 1, pulls: [] }));
  const env = { ...process.env, ...IDENTITY, PATH: `${bin}:${process.env.PATH}`, GH_STUB_STATE: stateFile };
  let clones = 0;

  const ctx = {
    root,
    bare,
    state: () => JSON.parse(readFileSync(stateFile, 'utf8')),
    setState(change) {
      const value = ctx.state();
      change(value);
      writeFileSync(stateFile, JSON.stringify(value));
    },
    clone() {
      const dir = path.join(root, `clone-${(clones += 1)}`);
      sh(root, 'git', 'clone', '--quiet', bare, dir);
      return dir;
    },
    run(cwd, ...args) {
      const result = spawnSync(process.execPath, [tool, ...args], { cwd, encoding: 'utf8', env });
      return { code: result.status, out: result.stdout, err: result.stderr };
    },
    gh(cwd, ...args) {
      return JSON.parse(execFileSync('gh-agent', [...args, '--json'], { cwd, encoding: 'utf8', env }) || 'null');
    },
    pull(number) {
      return ctx.state().pulls.find((pr) => pr.number === number);
    },
    /** An agent's task: a branch from the integration branch with one commit, pushed, with its pull request. */
    task(cwd, branch, base, edit, body = 'Before merge: No additional action required.\n') {
      sh(cwd, 'git', 'fetch', '--quiet', 'origin');
      sh(cwd, 'git', 'switch', '--quiet', '-c', branch, `origin/${base}`);
      edit(cwd);
      sh(cwd, 'git', 'commit', '--quiet', '-am', `Change ${branch}`);
      sh(cwd, 'git', 'push', '--quiet', 'origin', `HEAD:refs/heads/${branch}`);
      return ctx.gh(cwd, 'pr', 'create', '--head', branch, '--base', base, '--title', `Task ${branch}`, '--body-file', write(body))
        .pull_request.number;
    },
    /** The person squash-merges the integration pull request; GitHub deletes its branch and moves pull requests onto main. */
    ownerMerge(number) {
      ctx.setState((value) => {
        const pr = value.pulls.find((entry) => entry.number === number);
        const tree = sh(root, 'git', '-C', bare, 'merge-tree', '--write-tree', 'refs/heads/main', `refs/heads/${pr.head}`).split('\n')[0];
        pr.headSha = sh(root, 'git', '-C', bare, 'rev-parse', `refs/heads/${pr.head}`);
        // GitHub keeps the head of every pull request under refs/pull.
        sh(root, 'git', '-C', bare, 'update-ref', `refs/pull/${number}/head`, pr.headSha);
        const sha = sh(root, 'git', '-C', bare, 'commit-tree', tree, '-p', 'refs/heads/main', '-m', `${pr.title} (#${number})`);
        sh(root, 'git', '-C', bare, 'update-ref', 'refs/heads/main', sha);
        sh(root, 'git', '-C', bare, 'update-ref', '-d', `refs/heads/${pr.head}`);
        pr.state = 'closed';
        pr.merged = true;
        for (const other of value.pulls) if (other.state === 'open' && other.base === pr.head) other.base = 'main';
      });
    }
  };
  function write(text) {
    const file = path.join(root, `body-${Math.random().toString(36).slice(2)}.md`);
    writeFileSync(file, text);
    return file;
  }
  return ctx;
}

const today = () => {
  const date = new Date();
  return [date.getFullYear(), date.getMonth() + 1, date.getDate()].map((part) => String(part).padStart(2, '0')).join('-');
};
const replaceLine = (from, to) => (cwd) => {
  const file = path.join(cwd, 'notes.txt');
  writeFileSync(file, readFileSync(file, 'utf8').replace(from, to));
};
const append = (text) => (cwd) => {
  const file = path.join(cwd, 'notes.txt');
  writeFileSync(file, readFileSync(file, 'utf8') + text);
};
const fileOn = (ctx, ref) => sh(ctx.root, 'git', '-C', ctx.bare, 'show', `refs/heads/${ref}:notes.txt`);

test('ensure creates one integration branch and pull request, and later calls find it', () => {
  const ctx = setup();
  const agent = ctx.clone();
  assert.equal(ctx.run(agent, 'find').code, 1);

  const first = ctx.run(agent, 'ensure');
  assert.equal(first.code, 0, first.err);
  const name = `integration/${today()}-1`;
  assert.match(first.out, new RegExp(`^${name} #1 `));
  const pr = ctx.pull(1);
  assert.equal(pr.base, 'main');
  assert.equal(pr.head, name);
  assert.equal(pr.title, 'Integration: waiting for the first change');
  assert.match(pr.body, new RegExp(`Integration branch: \`${name}\``));
  assert.equal(sh(agent, 'git', '-C', ctx.bare, 'log', '-1', '--format=%s', `refs/heads/${name}`), 'Start integration branch');

  assert.match(ctx.run(ctx.clone(), 'ensure').out, new RegExp(`^${name} #1 `));
  assert.match(ctx.run(agent, 'find').out, new RegExp(`^${name} #1 `));
  assert.equal(ctx.state().pulls.length, 1);
});

test('ensure adopts a branch another agent just created instead of making a second one', () => {
  const ctx = setup();
  const other = ctx.clone();
  // Another agent pushed its start commit but has not opened the pull request yet.
  const base = sh(other, 'git', 'rev-parse', 'origin/main');
  const sha = sh(other, 'git', 'commit-tree', 'origin/main^{tree}', '-p', base, '-m', 'Start integration branch');
  sh(other, 'git', 'push', '--quiet', 'origin', `${sha}:refs/heads/integration/${today()}-1`);

  const result = ctx.run(ctx.clone(), 'ensure');
  assert.equal(result.code, 0, result.err);
  assert.match(result.out, new RegExp(`^integration/${today()}-1 #1 `));
  assert.equal(ctx.state().pulls.length, 1);
});

test('the flow does not apply where squash merges are off', () => {
  const ctx = setup({ squash: false });
  const result = ctx.run(ctx.clone(), 'ensure');
  assert.equal(result.code, 4);
  assert.match(result.err, /does not allow squash merges/);
});

test("the flow does not apply in a clone the owner exempted from the Git guard's main rules", () => {
  const ctx = setup();
  const clone = ctx.clone();
  sh(clone, 'git', 'config', '--local', 'agents.allowMain', 'true');
  const result = ctx.run(clone, 'ensure');
  assert.equal(result.code, 4);
  assert.match(result.err, /exempted this clone/);
  assert.equal(ctx.state().pulls.length, 0);
});

test('merge squashes a task into the integration branch and lists it with its handoff', () => {
  const ctx = setup();
  const agent = ctx.clone();
  ctx.run(agent, 'ensure');
  const name = `integration/${today()}-1`;
  const task = ctx.task(agent, 'feat/a', name, append('four\n'), 'Before merge: Rotate the key.\n\nAfter merge: No additional action required.\n');

  assert.equal(ctx.run(agent, 'merge', '1').code, 1, 'the integration pull request is for the person');
  const result = ctx.run(agent, 'merge', String(task));
  assert.equal(result.code, 0, result.err);
  assert.match(fileOn(ctx, name), /four/);
  const integration = ctx.pull(1);
  assert.equal(integration.title, 'Integration: Task feat/a', 'with no summary, one change names the bundle');
  assert.match(integration.body, new RegExp(`- \\*\\*Task feat/a\\*\\* \\(#${task}\\)`));
  assert.match(integration.body, new RegExp(`Before merge: \\(#${task}\\) Rotate the key\\.`));
  assert.match(integration.body, /After merge: No additional action required\./);
  assert.ok(integration.comments.some((entry) => entry.body.startsWith(`integration-branch: merged #${task}`)));
});

test('merge refuses a task aimed elsewhere, and a conflict is fixed by the agent with rebase', () => {
  const ctx = setup();
  const a = ctx.clone();
  const b = ctx.clone();
  ctx.run(a, 'ensure');
  const name = `integration/${today()}-1`;
  const taskA = ctx.task(a, 'feat/a', name, replaceLine('two', 'two from a'));
  const taskB = ctx.task(b, 'feat/b', name, replaceLine('two', 'two from b'));
  const toMain = ctx.task(b, 'feat/c', 'main', append('c\n'));
  assert.match(ctx.run(b, 'merge', String(toMain)).err, /not the active integration branch/);

  assert.equal(ctx.run(a, 'merge', String(taskA)).code, 0);
  const refused = ctx.run(b, 'merge', String(taskB));
  assert.equal(refused.code, 1);
  assert.match(refused.err, /conflicts with/);

  sh(b, 'git', 'switch', '--quiet', 'feat/b');
  const stopped = ctx.run(b, 'rebase');
  assert.equal(stopped.code, 1);
  assert.match(stopped.err, /the rebase stopped/);
  writeFileSync(path.join(b, 'notes.txt'), 'one\ntwo from a\ntwo from b\nthree\n');
  sh(b, 'git', 'add', 'notes.txt');
  execFileSync('git', ['-c', 'core.editor=true', 'rebase', '--continue'], { cwd: b, env: { ...process.env, ...IDENTITY } });
  sh(b, 'git', 'push', '--quiet', '--force-with-lease', 'origin', 'HEAD:refs/heads/feat/b');

  const merged = ctx.run(b, 'merge', String(taskB));
  assert.equal(merged.code, 0, merged.err);
  assert.equal(fileOn(ctx, name), 'one\ntwo from a\ntwo from b\nthree');
});

test("after the person merges, a new branch starts and a task left behind rebases without replaying the old branch", () => {
  const ctx = setup();
  const a = ctx.clone();
  const b = ctx.clone();
  ctx.run(a, 'ensure');
  const first = `integration/${today()}-1`;
  const taskA = ctx.task(a, 'feat/a', first, replaceLine('one', 'one from a'));
  ctx.run(a, 'merge', String(taskA));
  // B branched after A merged, then the person merged the integration branch.
  const taskB = ctx.task(b, 'feat/b', first, replaceLine('three', 'three from b'), `Body.\n\nIntegration branch: ${first}\n`);
  ctx.ownerMerge(1);
  assert.equal(ctx.pull(taskB).base, 'main', 'GitHub moved it to main');

  const ensured = ctx.run(a, 'ensure');
  assert.equal(ensured.code, 0, ensured.err);
  const second = `integration/${today()}-2`;
  assert.match(ensured.out, new RegExp(`^${second} `));
  assert.equal(ctx.pull(taskB).base, second, 'ensure moved it back');
  assert.ok(ctx.pull(taskB).comments.some((entry) => entry.body.includes('old base ended at')));

  sh(b, 'git', 'switch', '--quiet', 'feat/b');
  const rebased = ctx.run(b, 'rebase');
  assert.equal(rebased.code, 0, rebased.err);
  assert.equal(sh(b, 'git', 'rev-list', '--count', `origin/${second}..HEAD`), '1', 'only the task commit moved');
  sh(b, 'git', 'push', '--quiet', '--force-with-lease', 'origin', 'HEAD:refs/heads/feat/b');
  assert.equal(ctx.run(b, 'merge', String(taskB)).code, 0);
  assert.equal(fileOn(ctx, second), 'one from a\ntwo\nthree from b');
});

test("a new name skips today's merged branch even when an older branch's pull request closed after it", () => {
  const ctx = setup();
  const agent = ctx.clone();
  ctx.run(agent, 'ensure');
  const task = ctx.task(agent, 'feat/a', `integration/${today()}-1`, append('four\n'));
  ctx.run(agent, 'merge', String(task));
  ctx.ownerMerge(1);
  // A later pull request from a branch dated the day before, such as one an agent adopted.
  ctx.setState((value) => {
    value.pulls.push({ number: value.next++, title: 'Integration: Older work', body: '', head: 'integration/2000-01-01-1',
      base: 'main', state: 'closed', merged: true, headSha: '', comments: [] });
  });

  const result = ctx.run(agent, 'ensure');
  assert.equal(result.code, 0, result.err);
  assert.match(result.out, new RegExp(`^integration/${today()}-2 `));
});

test('sync rebases the integration branch when main moves outside it, and tasks follow', () => {
  const ctx = setup();
  const a = ctx.clone();
  const b = ctx.clone();
  ctx.run(a, 'ensure');
  const name = `integration/${today()}-1`;
  const taskA = ctx.task(a, 'feat/a', name, replaceLine('one', 'one from a'));
  ctx.run(a, 'merge', String(taskA));
  const taskB = ctx.task(b, 'feat/b', name, replaceLine('three', 'three from b'));
  // A hotfix lands on main directly.
  const hotfix = ctx.clone();
  writeFileSync(path.join(hotfix, 'hotfix.txt'), 'fixed\n');
  sh(hotfix, 'git', 'add', 'hotfix.txt');
  sh(hotfix, 'git', 'commit', '--quiet', '-m', 'Hotfix');
  sh(hotfix, 'git', 'push', '--quiet', 'origin', 'HEAD:main');

  const synced = ctx.run(a, 'sync');
  assert.equal(synced.code, 0, synced.err);
  assert.equal(sh(ctx.root, 'git', '-C', ctx.bare, 'show', `refs/heads/${name}:hotfix.txt`), 'fixed');
  assert.ok(ctx.pull(1).comments.some((entry) => /previous head [0-9a-f]{40}/.test(entry.body)));
  assert.match(ctx.run(a, 'sync').err, /already contains main/);

  sh(b, 'git', 'switch', '--quiet', 'feat/b');
  const rebased = ctx.run(b, 'rebase');
  assert.equal(rebased.code, 0, rebased.err + rebased.out);
  assert.equal(sh(b, 'git', 'rev-list', '--count', `origin/${name}..HEAD`), '1');
  sh(b, 'git', 'push', '--quiet', '--force-with-lease', 'origin', 'HEAD:refs/heads/feat/b');
  assert.equal(ctx.run(b, 'merge', String(taskB)).code, 0);
  assert.equal(fileOn(ctx, name), 'one from a\ntwo\nthree from b');
});

test('merge reports a task that landed after the person merged the integration pull request', () => {
  const ctx = setup();
  const agent = ctx.clone();
  ctx.run(agent, 'ensure');
  const task = ctx.task(agent, 'feat/a', `integration/${today()}-1`, append('late\n'));
  ctx.setState((value) => (value.ownerMergesIntegration = 'before'));
  const result = ctx.run(agent, 'merge', String(task));
  assert.equal(result.code, 5);
  assert.match(result.err, /closed while #\d+ was merging/);
});

test('merge does not report a race when the task landed just before the person merged', () => {
  const ctx = setup();
  const agent = ctx.clone();
  ctx.run(agent, 'ensure');
  const task = ctx.task(agent, 'feat/a', `integration/${today()}-1`, append('in time\n'));
  ctx.setState((value) => (value.ownerMergesIntegration = 'after'));
  const result = ctx.run(agent, 'merge', String(task));
  assert.equal(result.code, 0, result.err);
  assert.match(result.err, /shipped with it/);
});

test('the summary names the bundle, the newest one wins, and each change adds its short version and decisions', () => {
  const ctx = setup();
  const agent = ctx.clone();
  ctx.run(agent, 'ensure');
  const name = `integration/${today()}-1`;
  const body = [
    '## The short version',
    '',
    'Agents now write pull requests for the person who merges them.',
    'Second line of the same paragraph.',
    '',
    'A later paragraph that stays on the task.',
    '',
    '## What needs your decision',
    '',
    '- Keep the old heading? I recommend renaming it.',
    '',
    'Before merge: No additional action required.',
    ''
  ].join('\n');
  const a = ctx.task(agent, 'feat/a', name, append('four\n'), body);
  ctx.run(agent, 'merge', String(a));
  const b = ctx.task(agent, 'feat/b', name, replaceLine('one', 'one from b'));
  ctx.run(agent, 'merge', String(b));
  assert.equal(ctx.pull(1).title, 'Integration: Task feat/a, and 1 more change', 'with no summary, the first title and a count');

  assert.equal(ctx.run(agent, 'summary', 'An old summary', 'Replaced below.').code, 0);
  const result = ctx.run(agent, 'summary', 'Pull requests now speak to the person managing agents', 'Every pull request', 'explains itself in plain words.');
  assert.equal(result.code, 0, result.err);
  const integration = ctx.pull(1);
  assert.equal(integration.title, 'Integration: Pull requests now speak to the person managing agents');
  assert.match(integration.body, /^## The short version\n\nEvery pull request explains itself in plain words\.\n\nThis pull request bundles 2 changes/);
  assert.doesNotMatch(integration.body, /old summary|Replaced below|later paragraph/);
  assert.match(integration.body, new RegExp(`\\(#${a}\\): Agents now write pull requests for the person who merges them\\. Second line of the same paragraph\\.`));
  assert.match(integration.body, new RegExp(`## What needs your decision\n\nFrom #${a}:\n\n- Keep the old heading\\? I recommend renaming it\\.`));
  assert.match(integration.body, /Automatic checks on this bundle: none are set up/);
  assert.match(integration.body, /<!-- `integration-branch describe`[^]*-->/);
  assert.equal(ctx.run(agent, 'summary', 'A title alone').code, 2, 'a summary needs a title and text');
});

test('notes survive every rewrite of the description', () => {
  const ctx = setup();
  const agent = ctx.clone();
  ctx.run(agent, 'ensure');
  assert.equal(ctx.run(agent, 'note', 'CI does not run for integration bases;', 'checks ran locally').code, 0);
  const task = ctx.task(agent, 'feat/a', `integration/${today()}-1`, append('four\n'));
  ctx.run(agent, 'merge', String(task));
  assert.match(ctx.pull(1).body, /## What to watch\n\n- CI does not run for integration bases; checks ran locally/);
});

test('a task cut before other tasks merged moves only its own commits after the person merges', () => {
  const ctx = setup();
  const a = ctx.clone();
  const b = ctx.clone();
  ctx.run(a, 'ensure');
  const first = `integration/${today()}-1`;
  // B branches first; A merges after, so the old branch's last tip is not in B's history.
  const taskB = ctx.task(b, 'feat/b', first, replaceLine('three', 'three from b'), `Body.\n\nIntegration branch: ${first}\n`);
  const taskA = ctx.task(a, 'feat/a', first, replaceLine('one', 'one from a'));
  assert.equal(ctx.run(a, 'merge', String(taskA)).code, 0);
  ctx.ownerMerge(1);
  assert.equal(ctx.run(a, 'ensure').code, 0);
  const second = `integration/${today()}-2`;

  sh(b, 'git', 'switch', '--quiet', 'feat/b');
  const rebased = ctx.run(b, 'rebase');
  assert.equal(rebased.code, 0, rebased.err);
  assert.equal(sh(b, 'git', 'rev-list', '--count', `origin/${second}..HEAD`), '1', 'only the task commit moved');
  sh(b, 'git', 'push', '--quiet', '--force-with-lease', 'origin', 'HEAD:refs/heads/feat/b');
  assert.equal(ctx.run(b, 'merge', String(taskB)).code, 0);
  assert.equal(fileOn(ctx, second), 'one from a\ntwo\nthree from b');
});

test('ensure reports an integration pull request that conflicts with main', () => {
  const ctx = setup();
  const a = ctx.clone();
  ctx.run(a, 'ensure');
  const name = `integration/${today()}-1`;
  ctx.run(a, 'merge', String(ctx.task(a, 'feat/a', name, replaceLine('two', 'two from a'))));
  const hotfix = ctx.clone();
  replaceLine('two', 'two from a hotfix')(hotfix);
  sh(hotfix, 'git', 'commit', '--quiet', '-am', 'Hotfix');
  sh(hotfix, 'git', 'push', '--quiet', 'origin', 'HEAD:main');

  const result = ctx.run(a, 'ensure');
  assert.equal(result.code, 6);
  assert.match(result.err, /conflicts with main; run `integration-branch sync`/);
});

test('a refused push is reported with git\'s own error, not as a race', () => {
  const ctx = setup();
  const a = ctx.clone();
  ctx.run(a, 'ensure');
  const name = `integration/${today()}-1`;
  ctx.run(a, 'merge', String(ctx.task(a, 'feat/a', name, append('four\n'))));
  const hotfix = ctx.clone();
  writeFileSync(path.join(hotfix, 'hotfix.txt'), 'fixed\n');
  sh(hotfix, 'git', 'add', 'hotfix.txt');
  sh(hotfix, 'git', 'commit', '--quiet', '-m', 'Hotfix');
  sh(hotfix, 'git', 'push', '--quiet', 'origin', 'HEAD:main');
  // A server rule that refuses rewriting integration branches.
  const hook = path.join(ctx.bare, 'hooks', 'pre-receive');
  writeFileSync(hook, '#!/bin/sh\necho "refused by a branch rule" >&2\nexit 1\n');
  chmodSync(hook, 0o755);

  const result = ctx.run(a, 'sync');
  assert.equal(result.code, 1);
  assert.match(result.err, /refused by a branch rule/);
  assert.doesNotMatch(result.err, /trying again|moved twice/);
  assert.equal(ctx.pull(1).comments.filter((entry) => entry.body.includes('previous head')).length, 1);
});

test('ensure keeps moving stranded pull requests past a failure, and a later call finishes the job', () => {
  const ctx = setup();
  const a = ctx.clone();
  ctx.run(a, 'ensure');
  const first = `integration/${today()}-1`;
  const marker = `Body.\n\nIntegration branch: ${first}\n`;
  const taskB = ctx.task(ctx.clone(), 'feat/b', first, replaceLine('two', 'two from b'), marker);
  const taskC = ctx.task(ctx.clone(), 'feat/c', first, replaceLine('three', 'three from c'), marker);
  ctx.ownerMerge(1);
  ctx.setState((value) => (value.failEdits = [taskB]));

  const failed = ctx.run(a, 'ensure');
  assert.equal(failed.code, 1);
  assert.match(failed.err, new RegExp(`could not move #${taskB}`));
  const second = `integration/${today()}-2`;
  assert.equal(ctx.pull(taskC).base, second, 'the failure did not stop the others');
  assert.equal(ctx.pull(taskB).base, 'main');

  ctx.setState((value) => (value.failEdits = []));
  const retried = ctx.run(a, 'ensure');
  assert.equal(retried.code, 0, retried.err);
  assert.equal(ctx.pull(taskB).base, second);
  assert.equal(ctx.pull(taskC).comments.length, 1, 'a moved pull request is not moved again');
});

test('a pull request is moved only with its rebase comment, which a later ensure posts after a failure', () => {
  const ctx = setup();
  const a = ctx.clone();
  ctx.run(a, 'ensure');
  const first = `integration/${today()}-1`;
  const task = ctx.task(ctx.clone(), 'feat/b', first, replaceLine('two', 'two from b'), `Body.\n\nIntegration branch: ${first}\n`);
  ctx.ownerMerge(1);
  ctx.setState((value) => (value.failComments = [task]));

  const failed = ctx.run(a, 'ensure');
  assert.equal(failed.code, 1);
  assert.match(failed.err, new RegExp(`could not tell #${task}`));
  const second = `integration/${today()}-2`;
  assert.equal(ctx.pull(task).base, 'main', 'its base moves only once the comment is posted');

  ctx.setState((value) => (value.failComments = []));
  assert.equal(ctx.run(a, 'ensure').code, 0);
  assert.equal(ctx.pull(task).base, second);
  const comments = ctx.pull(task).comments.filter((entry) => entry.body.includes(`to \`${second}\``));
  assert.equal(comments.length, 1);
  assert.match(comments[0].body, /old base ended at [0-9a-f]{40}/);
  assert.equal(ctx.run(a, 'ensure').code, 0);
  assert.equal(ctx.pull(task).comments.length, 1, 'never posted twice');
});

test('a refused move is reported with exit 3 without stopping the others or hiding the branch', () => {
  const ctx = setup();
  const a = ctx.clone();
  ctx.run(a, 'ensure');
  const first = `integration/${today()}-1`;
  const marker = `Body.\n\nIntegration branch: ${first}\n`;
  const taskB = ctx.task(ctx.clone(), 'feat/b', first, replaceLine('two', 'two from b'), marker);
  const taskC = ctx.task(ctx.clone(), 'feat/c', first, replaceLine('three', 'three from c'), marker);
  ctx.ownerMerge(1);
  ctx.setState((value) => (value.refuseEdits = [taskB]));

  const result = ctx.run(a, 'ensure');
  assert.equal(result.code, 3);
  assert.match(result.out, new RegExp(`^integration/${today()}-2 `), 'the branch is still printed');
  assert.match(result.err, /denied/);
  assert.equal(ctx.pull(taskC).base, `integration/${today()}-2`);
});

test('a moved pull request whose base change failed is moved on the next ensure without a second comment', () => {
  const ctx = setup();
  const a = ctx.clone();
  ctx.run(a, 'ensure');
  const first = `integration/${today()}-1`;
  const task = ctx.task(ctx.clone(), 'feat/b', first, replaceLine('two', 'two from b'), `Body.\n\nIntegration branch: ${first}\n`);
  ctx.ownerMerge(1);
  ctx.setState((value) => (value.failEdits = [task]));
  assert.equal(ctx.run(a, 'ensure').code, 1);
  ctx.setState((value) => (value.failEdits = []));
  assert.equal(ctx.run(a, 'ensure').code, 0);
  assert.equal(ctx.pull(task).base, `integration/${today()}-2`);
  assert.equal(ctx.pull(task).comments.length, 1);
});
