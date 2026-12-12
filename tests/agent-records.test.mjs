// Tests for skills/records/scripts/agent-records.mjs, through its command line only.
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, readFileSync, rmSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { afterEach, test } from 'node:test';

const tool = path.resolve(import.meta.dirname, '../skills/records/scripts/agent-records.mjs');
const made = [];
afterEach(() => {
  while (made.length > 0) rmSync(made.pop(), { recursive: true, force: true });
});

function run(cwd, ...args) {
  const env = { ...process.env, HOME: path.join(cwd, 'home') };
  delete env.INIT_CWD;
  const result = spawnSync(process.execPath, [tool, ...args], { cwd, encoding: 'utf8', env });
  return { code: result.status, out: result.stdout, err: result.stderr };
}

function write(root, file, text) {
  mkdirSync(path.dirname(path.join(root, file)), { recursive: true });
  writeFileSync(path.join(root, file), text);
}

const BUG = (n, title, area, extra = '') => `# ${n}. ${title}

- **Found:** 2026-01-01, in review
- **Fixed in:** PR #1
- **Area:** ${area}
- **Rule:** AGENTS.md
${extra}
## Symptom

It broke.

## Cause

The thing.

## Fix

Stopped doing it.
`;

const DECISION = (n, title, status, area = '') => `# ${n}. ${title}

- **Status:** ${status}
- **Date:** 2026-01-01
- **Decided by:** the owner
- **Where:** PR #1
${area ? `- **Area:** ${area}\n` : ''}
## Context

Why.

## Decision

What.
`;

/** A repository set up by `agent-records init`, with one source file and a topic. */
function repo(config = {}) {
  const root = mkdtempSync(path.join(tmpdir(), 'agent-records-'));
  made.push(root);
  execFileSync('git', ['init', '-q'], { cwd: root });
  write(root, '.agents/records.json', JSON.stringify(config));
  write(root, 'AGENTS.md', '# Guidance\n\nSee [the shell rules](docs/agents/shell.md).\n');
  write(root, 'docs/agents/shell.md', '# Shell rules\n\n- **Applies to:** `scripts/`, `*.sh`\n');
  write(root, 'scripts/install.sh', 'echo hi\n');
  assert.equal(run(root, 'init').code, 0);
  return root;
}

function addRecords(root) {
  write(root, 'docs/bugs/0001-shell-error.md', BUG('0001', 'Shell error', '`scripts/install.sh`'));
  write(root, 'docs/bugs/0002-missing-command.md', BUG('0002', 'Missing command', '`scripts/`', '- **Class:** none; no class fits\n'));
  write(root, 'docs/decisions/0001-use-shell.md', DECISION('0001', 'Use shell', 'Active, amended by [0002](0002-use-perl.md)', '`scripts/install.sh`'));
  write(root, 'docs/decisions/0002-use-perl.md', DECISION('0002', 'Use perl', 'Superseded by [0001](0001-use-shell.md)', '`scripts/install.sh`'));
  assert.equal(run(root, 'index').code, 0);
}

test('init scaffolds a repository that passes check, and never overwrites', () => {
  const root = repo();
  assert.equal(run(root, 'check').code, 0, run(root, 'check').err);
  write(root, 'docs/bugs/README.md', '# Mine\n\n## Index\n');
  const again = run(root, 'init');
  assert.match(again.out, /Nothing to create/);
  assert.match(readFileSync(path.join(root, 'docs/bugs/README.md'), 'utf8'), /^# Mine/);
});

test('index keeps the README text around its Index, and init leaves existing files alone', () => {
  const root = repo();
  const readme = path.join(root, 'docs/decisions/README.md');
  writeFileSync(readme, `${readFileSync(readme, 'utf8')}\n## How we decide\n\nBy talking.\n`);
  const bugs = path.join(root, 'docs/bugs/README.md');
  writeFileSync(bugs, `${readFileSync(bugs, 'utf8')}\n# Appendix\n\nProject text.\n`);
  addRecords(root);
  const text = readFileSync(readme, 'utf8');
  assert.match(text, /\| Use shell \| Active \|[\s\S]*## How we decide\n\nBy talking\.\n$/);
  assert.match(readFileSync(bugs, 'utf8'), /\| Missing command \|[\s\S]*# Appendix\n\nProject text\.\n$/);
  assert.equal(run(root, 'check').code, 0, run(root, 'check').err);

  const other = mkdtempSync(path.join(tmpdir(), 'agent-records-'));
  made.push(other);
  execFileSync('git', ['init', '-q'], { cwd: other });
  const mine = '# Our decisions\n\n## Index\n\n| hand | made |\n\n## Notes\n\nKeep.\n';
  write(other, 'docs/decisions/README.md', mine);
  assert.equal(run(other, 'init').code, 0);
  assert.equal(readFileSync(path.join(other, 'docs/decisions/README.md'), 'utf8'), mine);
});

test('index fills an Index heading at the end of a file or with CRLF endings', () => {
  for (const ending of ['# Bugs\n\n## Index', '# Bugs\r\n\r\n## Index\r\n']) {
    const root = repo();
    write(root, 'docs/bugs/README.md', ending);
    addRecords(root);
    assert.match(readFileSync(path.join(root, 'docs/bugs/README.md'), 'utf8'), /\| Shell error \|/);
    assert.equal(run(root, 'check').code, 0, run(root, 'check').err);
  }
});

test('check refuses a repository that keeps no records', () => {
  const root = mkdtempSync(path.join(tmpdir(), 'agent-records-'));
  made.push(root);
  execFileSync('git', ['init', '-q'], { cwd: root });
  const result = run(root, 'check');
  assert.equal(result.code, 2);
  assert.match(result.err, /run agent-records init/);
});

test('lookup names the topic, active decisions and bug rules', () => {
  const root = repo();
  addRecords(root);
  const { code, out } = run(root, 'scripts/install.sh');
  assert.equal(code, 0);
  assert.match(out, /docs\/agents\/shell\.md {2}Shell rules/);
  assert.match(out, /D0001 Use shell/);
  assert.doesNotMatch(out, /D0002/, 'a superseded decision governs nothing');
  assert.match(out, /B0001 Shell error[\s\S]*Rule: AGENTS\.md/);
  assert.match(out, /B0002 Missing command[\s\S]*Rule: AGENTS\.md/);
});

test('lookup resolves paths where they were typed and expands folders', () => {
  const root = repo();
  addRecords(root);
  execFileSync('git', ['add', '-A'], { cwd: root });
  const fromScripts = run(path.join(root, 'scripts'), 'install.sh');
  assert.match(fromScripts.out, /B0001/);
  const folder = run(root, 'scripts');
  assert.match(folder.out, /B0001 Shell error \(scripts\/install\.sh\)/);
  write(root, 'scripts/new/untracked.sh', 'echo\n');
  assert.match(run(root, 'scripts').out, /B0002 Missing command \([^)]*scripts\/new\/untracked\.sh/);
  const missing = run(root, 'scripts/nope.sh');
  assert.match(missing.err, /scripts\/nope\.sh does not exist/);
});

test('existing projects can drop retired options and hooks without losing their lessons', () => {
  const root = repo({ guards: [], guardRequirements: [], budgets: { topic: { file: 1 }, entry: { bullet: 1 } } });
  addRecords(root);
  write(root, 'docs/bugs/classes.md', '## Old class\n\nRecords: none yet.\n');
  write(root, 'docs/bugs/0003-old.md', BUG('0003', 'Old', '`scripts/`', '- **Guard:** `old.test.mjs`\n') + '\n## How to avoid it\n\nNever do the thing.\n');
  run(root, 'index');
  const result = run(root, 'check');
  assert.equal(result.code, 0, result.err);
  assert.match(result.err, /guards.*guardRequirements.*budgets\.topic.*budgets\.entry\.bullet/);
  assert.match(result.err, /Old class.*Its guard:/);
  const hook = run(root, 'staged');
  assert.equal(hook.code, 0);
  assert.match(hook.err, /remove .*staged/i);
  assert.equal(hook.out, '');
  assert.match(run(root, 'scripts/install.sh').out, /B0003 Old[\s\S]*Lesson: Never do the thing\./);
  const budgets = { topic: {}, entry: { bullet: 1 } };
  write(root, '.agents/records.json', JSON.stringify({ guards: [], budgets, typo: true, 'budgets.topic': true, 'budgets.entry.bullet': 1 }));
  assert.match(run(root, 'check').err, /unknown keys: typo, budgets\.topic, budgets\.entry\.bullet/);
});

test('index writes the tables and class lists, and check fails until it runs', () => {
  const root = repo();
  write(
    root,
    'docs/bugs/classes.md',
    `${readFileSync(path.join(root, 'docs/bugs/classes.md'), 'utf8')}\n## Repeated submit\n\nA double tap.\n\nIts guard: Submit once.\n\nRecords: none yet.\n`,
  );
  addRecords(root);
  write(root, 'docs/bugs/0003-double-tap.md', BUG('0003', 'Double tap', '`scripts/install.sh`', '- **Class:** [Repeated submit](classes.md#repeated-submit)\n'));
  write(root, 'docs/bugs/0004-unrelated.md', BUG('0004', 'Unrelated', '`scripts/`', '- **Class:** none; unlike [Repeated submit](classes.md#repeated-submit)\n'));
  assert.match(run(root, 'check').err, /docs\/bugs\/README\.md: out of date/);
  run(root, 'index');
  assert.equal(run(root, 'check').code, 0, run(root, 'check').err);
  assert.match(readFileSync(path.join(root, 'docs/bugs/README.md'), 'utf8'), /\| \[0003\]\(0003-double-tap\.md\) \| Double tap \| PR #1 \|/);
  assert.match(readFileSync(path.join(root, 'docs/decisions/README.md'), 'utf8'), /\| Use perl \| Superseded by \[0001\]\(0001-use-shell\.md\) \|/);
  assert.match(run(root, 'scripts/install.sh').out, /Class: .*Repeated submit/);
  assert.match(readFileSync(path.join(root, 'docs/bugs/classes.md'), 'utf8'), /Records: \[B0003\]\(0003-double-tap\.md\)\./);
});

/** Run check on a repository with one broken thing and return its error output. */
function checkError(mutate, config) {
  const root = repo(config);
  addRecords(root);
  mutate(root);
  run(root, 'index');
  const result = run(root, 'check');
  assert.equal(result.code, 1, `expected a failure, got:\n${result.out}`);
  return result.err;
}

test('check rejects broken record headers', () => {
  assert.match(
    checkError((root) => write(root, 'docs/bugs/0003-x.md', BUG('0003', 'X', '`scripts/install.sh`').replace(/- \*\*Rule:.*\n/, ''))),
    /0003-x\.md: missing the "Rule" line/,
  );
  assert.match(
    checkError((root) => write(root, 'docs/decisions/0003-x.md', DECISION('0003', 'X', 'Maybe'))),
    /Status must start with Active, Proposed or Superseded/,
  );
  assert.match(checkError((root) => write(root, 'docs/bugs/0003-x.md', BUG('0003', 'X', 'the scripts'))), /Area line names no file/);
  assert.match(checkError((root) => write(root, 'docs/bugs/0003-x.md', BUG('0004', 'X', '`scripts/`'))), /title number does not match/);
  assert.match(checkError((root) => write(root, 'docs/bugs/3-x.md', 'stray')), /3-x\.md: not named NNNN/);
  for (const name of ['Symptom', 'Cause', 'Fix']) {
    const err = checkError((root) => write(root, 'docs/bugs/0003-x.md', BUG('0003', 'X', '`scripts/`').replace(`## ${name}`, '## Other')));
    assert.match(err, new RegExp(`no "${name}" section`));
  }
});

test('check rejects an Area that names a path that no longer exists', () => {
  assert.match(
    checkError((root) => write(root, 'docs/bugs/0003-x.md', BUG('0003', 'X', '`scripts/gone.sh`'))),
    /Area names scripts\/gone\.sh, which matches no file in the repository/,
  );
  // A bare file name or extension is a pattern, not a path, and a superseded decision is history.
  const root = repo();
  addRecords(root);
  write(root, 'docs/bugs/0003-x.md', BUG('0003', 'X', '`install.sh`, `*.sh`, `install*`'));
  write(root, 'docs/decisions/0003-x.md', DECISION('0003', 'X', 'Superseded by [0001](0001-use-shell.md)', '`scripts/gone.sh`'));
  run(root, 'index');
  assert.equal(run(root, 'check').code, 0, run(root, 'check').err);
});

test('check rejects any Area entry the lookup cannot match', () => {
  for (const entry of ['`gone.sh`', '`*.py`', '`Dockerfile*`', '`lib/**/*.sh`'])
    assert.match(
      checkError((root) => write(root, 'docs/bugs/0003-x.md', BUG('0003', 'X', entry))),
      new RegExp(`Area names ${entry.slice(1, -1).replace(/[.*?]/g, '\\$&')}, which matches no file`),
    );
});

test('a slashless glob Area matches by file name', () => {
  const root = repo();
  addRecords(root);
  write(root, 'docs/bugs/0003-x.md', BUG('0003', 'Named by glob', '`inst*.sh`'));
  run(root, 'index');
  assert.equal(run(root, 'check').code, 0, run(root, 'check').err);
  assert.match(run(root, 'scripts/install.sh').out, /B0003 Named by glob/);
});

test('each class describes its guard and a bug links its class or says none', () => {
  for (const guard of ['', 'Its guard: ', 'Its guard: One\nIts guard: Two']) {
    const err = checkError((root) => write(root, 'docs/bugs/classes.md', `## Double tap\n\n${guard}\n\nRecords: none yet.\n`));
    assert.match(err, /Double tap.*Its guard:/);
  }
  for (const invalid of ['none', 'missing', '[Unlisted](classes.md#missing)']) {
    const err = checkError((root) => write(root, 'docs/bugs/0003-x.md', BUG('0003', 'X', '`scripts/`', `- **Class:** ${invalid}\n`)));
    assert.match(err, /0003-x\.md: its Class line links no class|0003-x\.md: Class names missing/);
  }
});

test('check rejects dead links, missing anchors and unknown record IDs', () => {
  assert.match(checkError((root) => write(root, 'AGENTS.md', '# G\n\n[x](docs/agents/shell.md) [y](nope.md)\n')), /AGENTS\.md: links to nope\.md, which does not exist/);
  assert.match(
    checkError((root) => write(root, 'AGENTS.md', '# G\n\n[x](docs/agents/shell.md#nowhere)\n')),
    /links to docs\/agents\/shell\.md#nowhere, which has no such heading/,
  );
  assert.match(checkError((root) => write(root, 'AGENTS.md', '# G\n\n[x](docs/agents/shell.md) See B0042.\n')), /AGENTS\.md: cites B0042, which has no record/);
  assert.match(
    checkError((root) => write(root, 'tests/install.test.mjs', '// Covers B0002 and D0099.\n'), { citers: ['tests/*.mjs'] }),
    /tests\/install\.test\.mjs: cites D0099/,
  );
});

test('check routes every topic and enforces the entry file budget', () => {
  assert.match(checkError((root) => write(root, 'AGENTS.md', '# G\n')), /AGENTS\.md: does not name docs\/agents\/shell\.md/);
  assert.match(checkError((root) => write(root, 'docs/agents/shell.md', '# Shell\n')), /shell\.md: missing the "Applies to" line/);
  assert.match(
    checkError((root) => write(root, 'AGENTS.md', `# G\n\n[x](docs/agents/shell.md)\n\n- ${'a'.repeat(50)}\n`), { budgets: { entry: { file: 40 } } }),
    /AGENTS\.md: \d+ bytes, over its 40-byte budget/,
  );
});

test('new fills in the template from the folder README, and index escapes pipes', () => {
  const root = repo();
  const readme = path.join(root, 'docs/bugs/README.md');
  writeFileSync(readme, readFileSync(readme, 'utf8').replace('- **Rule:**', '- **Ticket:** JIRA-n\n- **Rule:**'));
  const { out } = run(root, 'new', 'bug', 'a | b');
  assert.match(readFileSync(path.join(root, out.trim()), 'utf8'), /- \*\*Ticket:\*\* JIRA-n/);
  run(root, 'index');
  assert.match(readFileSync(readme, 'utf8'), /\| a \\\| b \|/);
});

test('new numbers the next record from its template', () => {
  const root = repo();
  addRecords(root);
  const { code, out } = run(root, 'new', 'bug', 'Cache', 'served stale data!');
  assert.equal(code, 0);
  assert.equal(out.trim(), 'docs/bugs/0003-cache-served-stale-data.md');
  const text = readFileSync(path.join(root, out.trim()), 'utf8');
  assert.match(text, /^# 0003\. Cache served stale data!\n/);
  assert.match(text, /- \*\*Found:\*\* \d{4}-\d{2}-\d{2},/);
  assert.doesNotMatch(text, /How to avoid it|Guard:/);
  assert.equal(run(root, 'new', 'idea', 'x').code, 2);
});

test('check reads file lists larger than a default child-process buffer', () => {
  const root = repo({ citers: ['notes/**/*.txt'] });
  addRecords(root);
  // About 1.2 MB of untracked file names, past Node's 1 MiB execFileSync default.
  const stem = 'n'.repeat(230);
  for (let dir = 0; dir < 10; dir++) {
    mkdirSync(path.join(root, 'notes', `d${dir}`), { recursive: true });
    for (let i = 0; i < 500; i++) writeFileSync(path.join(root, 'notes', `d${dir}`, `${stem}${i}.txt`), '');
  }
  const result = run(root, 'check');
  assert.equal(result.code, 0, result.err);
});

test('a glob in an Area matches the files it names', () => {
  const root = repo();
  addRecords(root);
  write(root, 'docs/bugs/0003-x.md', BUG('0003', 'Globbed bug', '`scripts/*.sh`'));
  run(root, 'index');
  assert.equal(run(root, 'check').code, 0, run(root, 'check').err);
  assert.match(run(root, 'scripts/install.sh').out, /B0003 Globbed bug/);
  assert.doesNotMatch(run(root, 'docs/agents/shell.md').out, /B0003/);
});

test('a title after -- is taken as words, not paths', () => {
  const root = repo();
  const { out } = run(root, 'new', 'bug', '--', '--config', 'leaked');
  assert.equal(out.trim(), 'docs/bugs/0001-config-leaked.md');
});

test('a path after -- is looked up even when it names a command', () => {
  const root = repo();
  const { code, err } = run(root, '--', 'check');
  assert.equal(code, 0);
  assert.match(err, /check does not exist; looking it up as written/);
});

test('lookup through a symlinked path finds the same records', () => {
  const root = repo();
  addRecords(root);
  const link = `${root}-link`;
  symlinkSync(root, link);
  made.push(link);
  assert.match(run(root, path.join(link, 'scripts/install.sh')).out, /B0001 Shell error \(scripts\/install\.sh\)/);
});

test('a wrapped header line keeps every entry for lookup and check', () => {
  const root = repo();
  addRecords(root);
  write(root, 'docs/agents/shell.md', '# Shell rules\n\n- **Applies to:** `*.sh`,\n  `scripts/`\n');
  write(root, 'docs/bugs/0003-x.md', BUG('0003', 'Wrapped', '`AGENTS.md`, and the script it runs\n  in `scripts/install.sh`'));
  run(root, 'index');
  assert.equal(run(root, 'check').code, 0);
  assert.match(run(root, 'scripts/install.sh').out, /docs\/agents\/shell\.md[\s\S]*B0003 Wrapped/);
});

test('check reports a header line no reader would see', () => {
  assert.match(
    checkError((root) =>
      write(root, 'docs/bugs/0003-x.md', BUG('0003', 'X', '`scripts/install.sh`').replace('- **Rule:**', 'Rule: none\n- **Rule:**')),
    ),
    /0003-x\.md:6: "Rule: none" is neither the title/,
  );
});

test('a record with CRLF line endings reads like any other', () => {
  const root = repo();
  addRecords(root);
  write(root, 'docs/bugs/0003-x.md', BUG('0003', 'Windows', '`scripts/install.sh`').replace(/\n/g, '\r\n'));
  run(root, 'index');
  assert.equal(run(root, 'check').code, 0, run(root, 'check').err);
  assert.match(run(root, 'scripts/install.sh').out, /B0003 Windows[\s\S]*Rule: AGENTS\.md/);
});

test('check reports a header field given twice', () => {
  assert.match(
    checkError((root) => write(root, 'docs/bugs/0003-x.md', BUG('0003', 'X', '`scripts/install.sh`').replace('- **Rule:**', '- **Area:** `AGENTS.md`\n- **Rule:**'))),
    /0003-x\.md:6: a second "Area" line/,
  );
});

test('lookup keeps a symlink under its own name, and skips links out of the repository', () => {
  const root = repo();
  addRecords(root);
  symlinkSync('install.sh', path.join(root, 'scripts/link.sh'));
  write(root, 'docs/bugs/0003-x.md', BUG('0003', 'Linked', '`scripts/link.sh`'));
  const outside = mkdtempSync(path.join(tmpdir(), 'agent-records-out-'));
  made.push(outside);
  symlinkSync(outside, path.join(root, 'scripts/out'));
  run(root, 'index');
  assert.equal(run(root, 'check').code, 0, run(root, 'check').err);
  assert.match(run(root, 'scripts/link.sh').out, /B0003 Linked/);
  const out = run(root, 'scripts/out');
  assert.equal(out.code, 0, out.err);
});

test('lookup adds matching home topics without importing them into project checks', () => {
  const root = repo();
  const home = path.join(root, 'home');
  write(home, '.agents/shell.md', '# Shared shell\n\n- **Applies to:** `*.sh`\n\n[missing](missing.md)\n');
  write(home, '.agents/db.md', '# Shared database\n\n- **Applies to:** `*.sql`\n');
  mkdirSync(path.join(home, '.agents/not-a-file.md'));
  const lookup = run(root, 'scripts/install.sh');
  assert.equal(lookup.code, 0, lookup.err);
  assert.match(lookup.out, /docs\/agents\/shell\.md/);
  assert.match(lookup.out, /~\/\.agents\/shell\.md  Shared shell/);
  assert.doesNotMatch(lookup.out, /Shared database/);
  assert.equal(run(root, 'check').code, 0);
});

function labeledRepo(config = {}) {
  const root = repo(config);
  addRecords(root);
  write(root, 'docs/agents/shell.md', '# Shell rules\n\n- **Applies to:** `scripts/`\n\n## Install\n\n' +
    '- **Use tools:** Read [the manual](../../AGENTS.md). (Principle: know)\n' +
    '- **Use tools safely:** Keep backups. (Principle: cause)\n' +
    '- **Report errors:** Show failures. (Principle: true)\n');
  return root;
}

function setRule(root, rule) {
  const bug = BUG('0001', 'Shell error', '`scripts/install.sh`').replace('Rule:** AGENTS.md', 'Rule:** ' + rule);
  write(root, 'docs/bugs/0001-shell-error.md', bug + '\n## How to avoid it\n\nEarlier lesson.\n');
}

test('lookup and check resolve linked rules by exact label or unambiguous opening words', () => {
  const root = labeledRepo({ ruleRecords: ['docs/bugs/0001-*.md'] });
  const point = (line) => setRule(root, line);
  const link = '[Shell](../agents/shell.md#install)';
  point(link + ' "Use tools" and “Report” (formerly "Old").');
  const result = run(root, 'scripts/install.sh');
  assert.match(result.out, /Use tools: Read the manual\./);
  assert.match(result.out, /Report errors: Show failures/);
  assert.doesNotMatch(result.out, /Keep backups/);
  assert.equal(run(root, 'check').code, 0);
  point(link + ' "Use"');
  assert.match(run(root, 'check').err, /names 2 labels/);
  point(link + ' "Us"');
  assert.match(run(root, 'check').err, /names no bold label/);
  point(link);
  assert.match(run(root, 'check').err, /quotes no label/);
  point('See the docs');
  assert.match(run(root, 'check').err, /links no guidance file/);
});

test('principle tags are checked only on rule bullets in configured sections outside fences', () => {
  const root = repo({ tagged: { 'docs/agents/shell.md': { except: ['Examples'] } } });
  const mark = (end) => write(root, 'docs/agents/shell.md', '# Shell\n- **Applies to:** `*.sh`\n' +
    '## Rules\n```md\n- **Example:** No tag\n```\n- **Watch:** Run it.' + end + '\n## Examples\n- **Example:** No tag\n');
  mark(' (Principle: watch)');
  assert.equal(run(root, 'check').code, 0);
  for (const end of ['', ' (Principle: wrong)', ' (Principle: watch) twice', ' (Principle: less) (Principle: watch)']) {
    mark(end);
    assert.match(run(root, 'check').err, /shell\.md:7:.*one .*Principle/);
  }
  write(root, 'docs/agents/shell.md', '# Shell\n- **Applies to:** `*.sh`\n');
  assert.match(run(root, 'check').err, /lacks.*Examples/);
});

test('code names the full guidance path and a single resolvable label, except for string constants', () => {
  const root = labeledRepo({ codeReferences: ['scripts/*.sh'] });
  const check = (text) => {
    write(root, 'scripts/install.sh', text + '\n');
    return run(root, 'check');
  };
  const valid = check('# docs/agents/shell.md "Install"\n# AGENTS.md\nrule="docs/agents/shell.md"\n# docs/agents/shell.md "Report"');
  assert.equal(valid.code, 0, valid.err);
  for (const invalid of ['shell.md "Report"', 'docs/agents/shell.md', 'docs/agents/shell.md: "Report"',
    'docs/agents/shell.md "Use"', 'docs/agents/shell.md "Wrong"', 'docs/agents/missing.md "Rule"', 'AGENTS.md “Rule”']) {
    assert.match(check('# ' + invalid).err, /scripts\/install\.sh:1:/, invalid);
  }
});

test('a document title cannot displace a rule beginning with the same words', () => {
  const root = labeledRepo({ ruleRecords: ['docs/bugs/0001-*.md'] });
  write(root, 'docs/agents/shell.md', '# Releases\n- **Applies to:** `scripts/`\n\n- **Releases are manual:** Ask the owner.\n');
  setRule(root, '[Shell](../agents/shell.md) "Releases"');
  assert.match(run(root, 'scripts/install.sh').out, /Releases are manual: Ask the owner/);
  assert.equal(run(root, 'check').code, 0);
});

test('tag and reference checks agree on examples inside fences of different lengths', () => {
  const root = labeledRepo({ tagged: { 'docs/agents/shell.md': {} }, codeReferences: ['scripts/*.sh'] });
  const example = '- **Example:** Fake.\n';
  write(root, 'docs/agents/shell.md', '# Shell\n- **Applies to:** `scripts/`\n\n' +
    '  ~~~md\n' + example + '  ~~~~\n````md\n```\n' + example + '````\n- **Example:** Real. (Principle: know)\n');
  write(root, 'scripts/install.sh', '# docs/agents/shell.md "Example"\n');
  const result = run(root, 'check');
  assert.equal(result.code, 0, result.err);
});

test('an unfinished second rule quote fails the check and retains the fallback lesson', () => {
  const root = labeledRepo({ ruleRecords: ['docs/bugs/0001-*.md'] });
  const point = (suffix) => setRule(root, '[Shell](../agents/shell.md) "Report" ' + suffix);
  point('and "Missing');
  assert.match(run(root, 'check').err, /unmatched quote/);
  assert.match(run(root, 'scripts/install.sh').out, /Lesson: Earlier lesson/);
  point('and “Use tools”');
  assert.equal(run(root, 'check').code, 0);
  assert.doesNotMatch(run(root, 'scripts/install.sh').out, /Earlier lesson/);
});

test('CRLF examples cannot supply a live rule or hide the lesson', () => {
  const root = labeledRepo({ tagged: { 'docs/agents/shell.md': {} }, ruleRecords: ['docs/bugs/0001-*.md'] });
  write(root, 'docs/agents/shell.md', '# Shell\r\n- **Applies to:** `*.sh`\r\n\r\n~~~md\r\n- **Example:** Fake.\r\n~~~\r\n');
  setRule(root, '[Shell](../agents/shell.md) "Example"');
  const check = run(root, 'check');
  assert.match(check.err, /names no bold label/);
  assert.doesNotMatch(check.err, /Principle/);
  const lookup = run(root, 'scripts/install.sh');
  assert.doesNotMatch(lookup.out, /Fake/);
  assert.match(lookup.out, /Lesson: Earlier lesson/);
});

test('lookup and check distinguish live and missing rules from linked history', () => {
  const root = labeledRepo({ ruleRecords: ['docs/bugs/0001-*.md'] });
  const reference = '[Shell](../agents/shell.md) "Report"';
  const record = (rule) => setRule(root, rule);
  record(reference + ' (formerly [Shell](../agents/shell.md) "Old rule")');
  const check = run(root, 'check');
  assert.equal(check.code, 0, check.err);
  assert.doesNotMatch(run(root, 'scripts/install.sh').out, /Lesson:/);
  record(reference + ' and [Other](../agents/deleted.md) "Missing"');
  assert.match(run(root, 'check').err, /Rule line.*deleted\.md/);
  assert.match(run(root, 'scripts/install.sh').out, /Lesson: Earlier lesson/);
});

test('equivalent configuration paths resolve the same rule in lookup and check', () => {
  const root = labeledRepo({ topics: './docs/agents/', ruleRecords: ['docs/bugs/0001-*.md'] });
  setRule(root, '[Shell](../agents/shell.md) "Report"');
  const check = run(root, 'check');
  assert.equal(check.code, 0, check.err);
  assert.match(run(root, 'scripts/install.sh').out, /docs\/agents\/shell.md: - Report errors: Show failures/);
});

test('a full path to another document with the same basename is a plain mention', () => {
  const root = repo({ tagged: { './skills/one/SKILL.md': {} }, codeReferences: ['scripts/*.sh'] });
  write(root, 'skills/one/SKILL.md', '# One\n## Review\n');
  write(root, 'skills/two/SKILL.md', '# Two\n');
  write(root, 'scripts/install.sh', '# skills/two/SKILL.md\n# skills/one/SKILL.md "Review"\n');
  const check = run(root, 'check');
  assert.equal(check.code, 0, check.err);
  write(root, 'scripts/install.sh', '# ../skills/one/SKILL.md "Review"\n# SKILL.md "Review"\n');
  const errors = run(root, 'check').err;
  assert.match(errors, /install\.sh:1: use the full guidance path/);
  assert.match(errors, /install\.sh:2: use the full guidance path/);
});

test('project selectors apply the same spelling rules to includes and exclusions', () => {
  const root = labeledRepo({
    ruleRecords: ['./docs/bugs/*.md', '!./docs/bugs/0002-*.md'],
    codeReferences: ['./scripts/**/*.sh', '!./scripts/excluded.sh'],
  });
  write(root, 'scripts/install.sh', '# docs/agents/shell.md "Missing"\n');
  write(root, 'scripts/excluded.sh', '# docs/agents/shell.md "Missing"\n');
  const check = run(root, 'check');
  assert.match(check.err, /0001-shell-error\.md: its Rule line/);
  assert.match(check.err, /scripts\/install\.sh:1:/);
  assert.doesNotMatch(check.err, /0002-missing-command|excluded\.sh/);
});

test('rooted links resolve dot segments before determining whether guidance is complete', () => {
  const root = labeledRepo({ ruleRecords: ['docs/bugs/0001-*.md'] });
  const point = (label) => setRule(root, `[One](../agents/shell.md) "Report" [Two](/./docs/agents/shell.md) "${label}"`);
  point('Missing');
  assert.match(run(root, 'check').err, /names no bold label/);
  assert.match(run(root, 'scripts/install.sh').out, /Lesson: Earlier lesson/);
  point('Use tools');
  assert.equal(run(root, 'check').code, 0);
  assert.match(run(root, 'scripts/install.sh').out, /Use tools: Read the manual/);
});

test('equivalent tagged paths cannot silently replace a scope', () => {
  const root = repo();
  write(root, '.agents/records.json', JSON.stringify({ tagged: { 'AGENTS.md': {}, './AGENTS.md': {} } }));
  assert.match(run(root, 'check').err, /duplicate tagged path AGENTS.md/);
});

test('link titles and bracketed targets switch the active file for subsequent rule labels', () => {
  const root = labeledRepo({ ruleRecords: ['docs/bugs/0001-*.md'] });
  write(root, 'AGENTS.md', '# Guidance\n\nSee [Shell](docs/agents/shell.md).\n\n- **Apply:** Follow the entry.\n');
  const point = (link, label) => setRule(root, `[Entry](../../AGENTS.md) "Apply" [Shell](${link}) "${label}"`);
  for (const path of ['../agents/shell.md "Shell"', '<../agents/shell.md>']) {
    point(path, 'Apply');
    assert.match(run(root, 'check').err, /names no bold label or heading in docs\/agents\/shell.md/);
    assert.match(run(root, 'scripts/install.sh').out, /Lesson: Earlier lesson/);
    point(path, 'Report');
    assert.equal(run(root, 'check').code, 0);
    assert.match(run(root, 'scripts/install.sh').out, /Report errors: Show failures/);
  }
});

test('a topic index is ordinary prose unless explicitly configured as guidance', () => {
  const root = labeledRepo({ ruleRecords: ['docs/bugs/0001-*.md'], codeReferences: ['scripts/*.sh'] });
  write(root, 'docs/agents/README.md', '# Index\n\n## Topics\n');
  write(root, 'scripts/install.sh', '# Read docs/agents/README.md\n');
  setRule(root, '[Shell](../agents/shell.md) "Report" and [Index](../agents/README.md)');
  const check = run(root, 'check');
  assert.equal(check.code, 0, check.err);
  assert.doesNotMatch(run(root, 'scripts/install.sh').out, /Earlier lesson/);
  write(root, '.agents/records.json', JSON.stringify({ tagged: { 'docs/agents/README.md': {} }, codeReferences: ['scripts/*.sh'] }));
  assert.match(run(root, 'check').err, /write docs\/agents\/README.md/);
});

test('literal examples cannot supply a link or label, but rule names can include code', () => {
  const root = labeledRepo({ ruleRecords: ['docs/bugs/0001-*.md'] });
  const link = '[Shell](../agents/shell.md)';
  for (const example of ['`' + link + '` "Report"', link + ' `"Report"`', '``' + link + ' "Report"``']) {
    setRule(root, example);
    assert.match(run(root, 'check').err, /its Rule line/);
    assert.match(run(root, 'scripts/install.sh').out, /Earlier lesson/);
  }
  write(root, 'docs/agents/shell.md', '# Shell\n- **Applies to:** `scripts/`\n- **Run `tools`:** Use locally.\n');
  setRule(root, '[`Shell`](../agents/shell.md) "Run `tools`" and `[Missing](gone.md)`');
  const check = run(root, 'check');
  assert.equal(check.code, 0, check.err);
  assert.match(run(root, 'scripts/install.sh').out, /Run `tools`: Use locally/);
});

test('wrapped and nested link captions preserve the target for rules and anchors', () => {
  const root = labeledRepo({ ruleRecords: ['docs/bugs/0001-*.md'] });
  write(root, 'AGENTS.md', '# Guidance\n\nSee [Shell](docs/agents/shell.md).\n\n- **Apply:** Follow the entry.\n');
  for (const caption of ['Team rules', 'Team\n  rules', 'Team [new [v2]] “rules”']) {
    const point = (heading, label) => setRule(root,
      `[Entry](../../AGENTS.md) "Apply" [${caption}](../agents/shell.md#${heading}) "${label}"`);
    point('missing', 'Report');
    assert.match(run(root, 'check').err, /#missing, which has no such heading/);
    point('install', 'Apply');
    assert.match(run(root, 'check').err, /names no bold label or heading in docs\/agents\/shell.md/);
    assert.match(run(root, 'scripts/install.sh').out, /Earlier lesson/);
    point('install', 'Report');
    const check = run(root, 'check');
    assert.equal(check.code, 0, check.err);
    assert.match(run(root, 'scripts/install.sh').out, /Report errors: Show failures/);
  }
});
