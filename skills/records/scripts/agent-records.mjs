#!/usr/bin/env node
// agent-records: decision and bug records for a repository's agent guidance.
// See ../SKILL.md. Dependency-free; needs Node.js 20 or later.
//
//   agent-records <paths...>        For these files: the topic files whose rules cover them, the
//                                   active decisions that govern them, and the bug records that
//                                   name them, each bug with its lesson and the checks that guard it.
//   agent-records staged            Only the unguarded bug records for the staged files; prints
//                                   nothing when none matches. For a pre-commit hook.
//   agent-records check             Fail when a record, index, guard, link, anchor, cited ID or
//                                   budget is wrong. For the project's check command.
//   agent-records index             Write the generated index tables and bug-class lists.
//   agent-records new bug|decision <title...>
//                                   Create the next numbered record from its template.
//   agent-records init              Create the config, the record folders with their READMEs,
//                                   and the classes file where missing. Never overwrites a file.
//
// Options: --config <file> reads another config than <repo>/.agents/records.json. A path that
// collides with a command name is passed after `--`.

import { execFileSync } from 'node:child_process';
import { existsSync, lstatSync, mkdirSync, readdirSync, readFileSync, realpathSync, statSync, writeFileSync } from 'node:fs';
import path from 'node:path';

const CONFIG_FILE = '.agents/records.json';
const DEFAULTS = {
  entry: 'AGENTS.md',
  router: null,
  topics: 'docs/agents',
  decisions: 'docs/decisions',
  bugs: 'docs/bugs',
  classes: 'docs/bugs/classes.md',
  documents: [],
  citers: [],
  guards: [],
  guardRequirements: [],
  budgets: {},
  checkAreas: true,
};

const FIELDS = {
  bugs: { prefix: 'B', required: ['Found', 'Fixed in', 'Area', 'Rule'], column: 'Fixed in', label: 'Bug' },
  decisions: { prefix: 'D', required: ['Status', 'Date', 'Decided by', 'Where'], column: 'Status', label: 'Decision' },
};
const RECORD_FILE = /^(\d{4})-[a-z0-9-]+\.md$/;
const STATUS = /^(Active|Proposed|Superseded)\b/;
const RECORDS_LINE = /^Records: .*$/gm;

class UsageError extends Error {}

// --- repository and config ---------------------------------------------------

function typedIn() {
  // A package script runs from the project root; INIT_CWD is where it was typed.
  return process.env.INIT_CWD ?? process.cwd();
}

function repoRoot() {
  try {
    return realpathSync(execFileSync('git', ['rev-parse', '--show-toplevel'], { cwd: typedIn(), encoding: 'utf8' }).trim());
  } catch {
    throw new UsageError('agent-records: run it inside a Git repository.');
  }
}

function loadConfig(root, configPath) {
  const file = configPath ? path.resolve(typedIn(), configPath) : path.join(root, CONFIG_FILE);
  if (!existsSync(file)) {
    if (configPath) throw new UsageError(`agent-records: ${configPath} does not exist.`);
    return { ...DEFAULTS, configFile: null };
  }
  let parsed;
  try {
    parsed = JSON.parse(readFileSync(file, 'utf8'));
  } catch (error) {
    throw new UsageError(`agent-records: ${file} is not valid JSON: ${error.message}`);
  }
  const unknown = Object.keys(parsed).filter((key) => !(key in DEFAULTS) && !key.startsWith('$'));
  if (unknown.length > 0) throw new UsageError(`agent-records: ${file} has unknown keys: ${unknown.join(', ')}`);
  return { ...DEFAULTS, ...parsed, configFile: file };
}

function makeRepo(root, config) {
  const abs = (file) => path.join(root, file);
  const exists = (file) => existsSync(abs(file));
  const isFile = (file) => exists(file) && statSync(abs(file)).isFile();
  const read = (file) => readFileSync(abs(file), 'utf8');
  // File lists outgrow execFileSync's 1 MiB default output buffer in a large repository.
  const git = (...args) =>
    execFileSync('git', args, { cwd: root, encoding: 'utf8', maxBuffer: 256 * 1024 * 1024 }).split('\0').filter(Boolean);
  /** The repository's files, tracked or new and not ignored: the one list lookups and checks use. */
  const files = (...paths) =>
    git('ls-files', '-z', '--cached', '--others', '--exclude-standard', '--', ...paths).filter((file) => existsSync(abs(file)));
  return { root, config, abs, exists, isFile, read, git, files };
}

// --- parsing -----------------------------------------------------------------

/**
 * A record or topic file, parsed once so that lookup, index and check all read the same thing.
 * The header is the text before the first `## ` heading: its `# ` title and its
 * `- **Field:** value` lines, where an indented line continues the field above it. Any other
 * header line is kept in `unread`, and check() reports it, because no reader would see it.
 */
function parseDoc(raw) {
  const text = raw.replace(/\r\n?/g, '\n');
  const fields = new Map();
  const unread = [];
  let title;
  let current;
  const lines = text.split('\n');
  let line = 0;
  for (; line < lines.length && !lines[line].startsWith('## '); line++) {
    const value = lines[line];
    const fieldLine = /^- \*\*([^*]+):\*\*(?: (.*))?$/.exec(value);
    if (fieldLine && fields.has(fieldLine[1])) {
      unread.push({ line: line + 1, value, reason: `a second "${fieldLine[1]}" line; join it to the first` });
      current = undefined;
    } else if (fieldLine) {
      current = fieldLine[1];
      fields.set(current, (fieldLine[2] ?? '').trim());
    } else if (current !== undefined && /^\s+\S/.test(value)) fields.set(current, `${fields.get(current)} ${value.trim()}`.trim());
    else if (value.trim() === '') current = undefined;
    else if (title === undefined && value.startsWith('# ')) title = value.slice(2).trim();
    else unread.push({ line: line + 1, value });
  }
  const sections = new Map();
  for (const part of lines.slice(line).join('\n').split(/^(?=## )/m)) {
    const heading = /^## (.+)$/m.exec(part)?.[1]?.trim();
    const body = part.replace(/^## .*\n?/, '').trim().replace(/\s*\n\s*/g, ' ');
    if (heading !== undefined && body) sections.set(heading, body);
  }
  return { text, title, fields, sections, unread };
}

/** The files a header line names in backticks: a repository path, a bare file name or `*.ext`. */
function backticked(value) {
  return [...(value ?? '').matchAll(/`([^`]+)`/g)].map((match) => match[1]);
}

/**
 * Whether an Area entry names a file: without a slash it matches the file name (`*.ext` and
 * other globs included), with one the path, where a glob matches the whole path and a plain
 * path matches itself and the files in it. `check` runs every Area through this same function
 * against the repository's files, so an entry the lookup cannot match fails the check.
 */
function areaNamesFile(area, file) {
  const glob = /[*?]/.test(area);
  if (!area.includes('/')) return glob ? globRegex(area).test(path.posix.basename(file)) : path.posix.basename(file) === area;
  if (glob) return globRegex(area).test(file);
  return file === area || file.startsWith(area.endsWith('/') ? area : `${area}/`);
}

/** A glob as a regular expression: `**` crosses folders, `*` and `?` stay inside one. */
function globRegex(glob) {
  let out = '';
  for (let i = 0; i < glob.length; i++) {
    const char = glob[i];
    if (char === '*' && glob[i + 1] === '*') {
      const slash = glob[i + 2] === '/';
      out += slash ? '(?:.*/)?' : '.*';
      i += slash ? 2 : 1;
    } else if (char === '*') out += '[^/]*';
    else if (char === '?') out += '[^/]';
    else out += char.replace(/[.+^${}()|[\]\\]/g, '\\$&');
  }
  return new RegExp(`^${out}$`);
}

/** Whether a path matches a pattern list, where a later `!pattern` excludes. */
function matchesPatterns(file, patterns) {
  let matched = false;
  for (const pattern of patterns) {
    if (pattern.startsWith('!')) {
      if (globRegex(pattern.slice(1)).test(file)) matched = false;
    } else if (globRegex(pattern).test(file)) matched = true;
  }
  return matched;
}

/** Markdown outside fenced code blocks, where templates keep placeholder links and IDs. */
function prose(text) {
  return text.replace(/^```[\s\S]*?^```/gm, '');
}

/** GitHub's anchor for a heading: lower case, punctuation dropped, spaces to hyphens. */
function slug(heading) {
  return heading
    .replace(/`/g, '')
    .toLowerCase()
    .replace(/[^\p{L}\p{N}\s_-]/gu, '')
    .replace(/\s/g, '-');
}

function anchors(text) {
  const seen = new Map();
  const found = new Set();
  for (const match of prose(text).matchAll(/^#{1,6} (.+)$/gm)) {
    const base = slug(match[1].trim());
    const count = seen.get(base) ?? 0;
    seen.set(base, count + 1);
    found.add(count === 0 ? base : `${base}-${count}`);
  }
  return found;
}

function readRecords(repo, folder) {
  const dir = repo.config[folder];
  if (!repo.exists(dir)) return [];
  return readdirSync(repo.abs(dir))
    .filter((name) => RECORD_FILE.test(name))
    .sort()
    .map((name) => {
      const file = `${dir}/${name}`;
      const doc = parseDoc(repo.read(file));
      const title = /^\d{4}\. (.+)$/.exec(doc.title ?? '')?.[1] ?? name;
      return { id: FIELDS[folder].prefix + name.slice(0, 4), file, title, doc, folder };
    });
}

function readTopics(repo) {
  const dir = repo.config.topics;
  if (!dir || !repo.exists(dir)) return [];
  return readdirSync(repo.abs(dir))
    .filter((name) => name.endsWith('.md') && name !== 'README.md')
    .sort()
    .map((name) => {
      const file = `${dir}/${name}`;
      const doc = parseDoc(repo.read(file));
      return { file, title: doc.title ?? name, doc, areas: backticked(doc.fields.get('Applies to')) };
    });
}

function readClasses(repo) {
  const file = repo.config.classes;
  if (!repo.exists(file)) return { preamble: '', classes: [], missing: true };
  const [preamble = '', ...sections] = repo.read(file).split(/^(?=## )/m);
  const classes = sections.map((text) => {
    const heading = /^## (.+)$/m.exec(text)?.[1] ?? '';
    return { anchor: slug(heading), heading, text };
  });
  return { preamble, classes, missing: false };
}

const field = (record, name) => record.doc.fields.get(name);
const areas = (record) => backticked(field(record, 'Area'));
const guards = (record) => backticked(field(record, 'Guard'));
const superseded = (record) => Boolean(field(record, 'Status')?.startsWith('Superseded'));
const recordClasses = (record) =>
  [...(field(record, 'Class') ?? '').matchAll(/\]\([^)#]*#([^)]+)\)/g)].map((match) => match[1]);

// --- lookup ------------------------------------------------------------------

/**
 * A path with symlinks in its folders resolved, since Git reports the real repository root. The
 * last part keeps its own name: Git tracks a symlink as a file under that name.
 */
function realPath(absolute) {
  const folder = path.dirname(absolute);
  let existing = folder;
  while (!existsSync(existing) && path.dirname(existing) !== existing) existing = path.dirname(existing);
  return path.join(realpathSync(existing), path.relative(existing, folder), path.basename(absolute));
}

function isSymlink(absolute) {
  try {
    return lstatSync(absolute).isSymbolicLink();
  } catch {
    return false;
  }
}

function typedFiles(repo, args) {
  return args.flatMap((arg) => {
    const absolute = realPath(path.resolve(typedIn(), arg));
    const file = path.relative(repo.root, absolute).split(path.sep).join('/');
    if (file.startsWith('../') || file === '..' || path.isAbsolute(file)) {
      console.error(`agent-records: ${arg} is outside the repository; skipped.`);
      return [];
    }
    if (!existsSync(absolute) && !isSymlink(absolute)) {
      console.error(`agent-records: ${arg} does not exist; looking it up as written.`);
      return [file];
    }
    // A symlink is a file to Git, even one that points at a folder.
    return lstatSync(absolute).isDirectory() ? repo.files(file || '.') : [file];
  });
}

function matching(items, areas, files) {
  return items.flatMap((item) => {
    const named = files.filter((file) => areas(item).some((area) => areaNamesFile(area, file)));
    return named.length > 0 ? [{ item, named }] : [];
  });
}

function which(named) {
  const shown = named.slice(0, 3).join(', ');
  return named.length > 3 ? `${shown} and ${named.length - 3} more` : shown;
}

function printRecords(found, withLesson) {
  for (const { item, named } of found) {
    console.log(`  ${item.id} ${item.title} (${which(named)})`);
    console.log(`        ${item.file}`);
    const lesson = withLesson ? item.doc.sections.get('How to avoid it') : undefined;
    // A terminal cannot follow a relative link, so keep only its text.
    if (lesson) console.log(`        Lesson: ${lesson.replace(/\[([^\]]+)\]\([^)]+\)/g, '$1')}`);
    const guardedBy = guards(item);
    if (guardedBy.length > 0) console.log(`        Guarded by: ${guardedBy.join(', ')}`);
  }
}


function staged(repo) {
  const files = repo.git('diff', '--cached', '--name-only', '-z');
  // The project's check, which the hook runs next, fails on a guarded bug's cause by itself.
  const unguarded = matching(readRecords(repo, 'bugs'), areas, files).filter(({ item }) => guards(item).length === 0);
  if (unguarded.length === 0) return;
  console.log('Bug records for the files in this commit that no check guards. Check the change does not bring one back:');
  printRecords(unguarded, true);
}

function lookup(repo, args) {
  const files = typedFiles(repo, args);
  const topics = matching(readTopics(repo), (topic) => topic.areas, files);
  const decisions = matching(
    readRecords(repo, 'decisions').filter((record) => !superseded(record)),
    areas,
    files,
  );
  const bugs = matching(readRecords(repo, 'bugs'), areas, files);
  if (topics.length > 0) {
    console.log('Guidance for these files. Read each before the first edit:');
    for (const { item } of topics) console.log(`  ${item.file}  ${item.title}`);
  } else console.log(`No topic file covers these files; ${repo.config.entry} routes the rest.`);
  if (decisions.length > 0) {
    console.log('Decisions that govern them. Read one before proposing an alternative:');
    printRecords(decisions, false);
  }
  if (bugs.length > 0) {
    console.log(
      'Bug records for them. Read an unguarded one in full before changing the code its fix put there; a guarded one only before changing or disabling its guard, or when the guard fails:',
    );
    printRecords(bugs, true);
  } else console.log('No bug record names these files.');
}

// --- generated files ---------------------------------------------------------

/** Where a README's `## Index` section starts and ends, or null; index and check both use it. */
function indexSection(text) {
  const heading = /^## Index[ \t]*\r?$/m.exec(text);
  if (!heading) return null;
  const rest = text.slice(heading.index + heading[0].length);
  // The section runs to the next heading of its level or higher; deeper headings are its own.
  const next = /^#{1,2} /m.exec(rest);
  return { start: heading.index, end: next ? heading.index + heading[0].length + next.index : text.length };
}

function indexCell(folder, record) {
  const value = field(record, FIELDS[folder].column) ?? '';
  if (folder === 'bugs') return value.replace(/ \(.*$/, '');
  return /^Superseded by \[[^\]]+\]\([^)]+\)/.exec(value)?.[0] ?? value.split(' ')[0] ?? '';
}

/** Each generated file with the content it should have: the index tables and the class lists. */
function generated(repo) {
  const files = new Map();
  for (const folder of Object.keys(FIELDS)) {
    const file = `${repo.config[folder]}/README.md`;
    if (!repo.exists(file)) continue;
    // Only the Index section is generated: the text before and after it is the project's own.
    // A README without that heading is left alone, and check() reports it.
    const text = repo.read(file);
    const index = indexSection(text);
    if (!index) continue;
    const head = text.slice(0, index.start);
    const tail = text.slice(index.end);
    const { label, column } = FIELDS[folder];
    const rows = readRecords(repo, folder).map(
      // A pipe in a title would split its table cell.
      (record) => `| [${record.id.slice(1)}](${path.basename(record.file)}) | ${record.title.replace(/\|/g, '\\|')} | ${indexCell(folder, record)} |`,
    );
    const table = rows.length > 0 ? `| # | ${label} | ${column} |\n|---|---|---|\n${rows.join('\n')}\n` : 'No records yet.\n';
    const section = `## Index\n\nGenerated from the records by \`agent-records index\`; do not edit it by hand.\n\n${table}`;
    files.set(file, `${head.replace(/\n*$/, '\n\n')}${section}${tail ? `\n${tail}` : ''}`);
  }

  // A class without exactly one Records line is left as it is; check() reports it.
  const { preamble, classes, missing } = readClasses(repo);
  if (!missing) {
    const bugs = readRecords(repo, 'bugs');
    const classDir = path.posix.dirname(repo.config.classes);
    const sections = classes.map(({ anchor, text }) => {
      if ((text.match(RECORDS_LINE) ?? []).length !== 1) return text;
      const members = bugs
        .filter((record) => recordClasses(record).includes(anchor))
        .map((record) => `[${record.id}](${path.posix.relative(classDir, record.file)})`);
      return text.replace(RECORDS_LINE, `Records: ${members.length > 0 ? members.join(', ') : 'none yet'}.`);
    });
    files.set(repo.config.classes, preamble + sections.join(''));
  }
  return files;
}

/** Write the generated sections; `only`, when given, limits the write to those files. */
function writeIndexes(repo, only) {
  for (const [file, text] of generated(repo))
    if ((!only || only.includes(file)) && repo.read(file) !== text) writeFileSync(repo.abs(file), text);
}

// --- check -------------------------------------------------------------------

function overBudget(file, text, budget) {
  const problems = [];
  const size = Buffer.byteLength(text);
  if (budget.file && size > budget.file)
    problems.push(`${file}: ${size} bytes, over its ${budget.file}-byte budget; move a section into a topic file or split the file`);
  if (budget.bullet)
    for (const [index, line] of text.split('\n').entries()) {
      const bytes = Buffer.byteLength(line);
      if (line.startsWith('- ') && bytes > budget.bullet)
        problems.push(`${file}:${index + 1}: a ${bytes}-byte bullet, over the ${budget.bullet}-byte cap; move any narration of past incidents to its record, or split the bullet`);
    }
  return problems;
}

function listFiles(repo, patterns) {
  if (patterns.length === 0) return [];
  return repo.files().filter((file) => matchesPatterns(file, patterns));
}

function checkRecord(repo, record, known, files, problems) {
  const { config } = repo;
  for (const name of FIELDS[record.folder].required)
    if (field(record, name) === undefined) problems.push(`${record.file}: missing the "${name}" line`);
  for (const { line, value, reason } of record.doc.unread)
    problems.push(
      `${record.file}:${line}: ${reason ?? `"${value.slice(0, 40)}" is neither the title, a "- **Field:** value" line nor an indented continuation`}, so no tool reads it`,
    );
  const number = /^(\d{4})\. ./.exec(record.doc.title ?? '')?.[1];
  if (number === undefined) problems.push(`${record.file}: its title must read "# NNNN. Title"`);
  else if (number !== record.file.match(/(\d{4})-[^/]*$/)[1])
    problems.push(`${record.file}: its title number does not match its file name`);

  const area = areas(record);
  // The lookup's own matcher decides, so the check passes exactly the entries a lookup can find.
  if (config.checkAreas && !superseded(record))
    for (const entry of area)
      if (!files.some((file) => areaNamesFile(entry, file)))
        problems.push(`${record.file}: its Area names ${entry}, which matches no file in the repository; update it to where that code lives now`);

  if (record.folder === 'decisions') {
    const status = field(record, 'Status');
    if (status !== undefined && !STATUS.test(status))
      problems.push(`${record.file}: its Status must start with Active, Proposed or Superseded`);
    return;
  }

  // `agent-records <paths>` finds a bug record only by the paths in its Area line.
  if (area.length === 0) problems.push(`${record.file}: its Area line names no file or folder in backticks`);
  if (!record.doc.sections.has('How to avoid it'))
    problems.push(`${record.file}: has no "How to avoid it" section for its lesson`);

  // A guard names the record it enforces, so neither can be dropped without the other.
  if (field(record, 'Guard') !== undefined) {
    const named = guards(record);
    if (named.length === 0) problems.push(`${record.file}: its Guard line names no check in backticks`);
    for (const requirement of config.guardRequirements)
      if (area.some((entry) => areaNamesFile(requirement.area, entry) || entry.startsWith(requirement.area)) && !named.includes(requirement.guard))
        problems.push(`${record.file}: its Area names ${requirement.area}, so its Guard needs ${requirement.guard} too: ${requirement.reason}`);
    for (const guard of named) {
      if (!matchesPatterns(guard, config.guards))
        problems.push(
          `${record.file}: its Guard ${guard} is not a check the project runs; only files matching "guards" in ${CONFIG_FILE} count, and a pattern belongs there only once the project's check runs it`,
        );
      else if (!repo.isFile(guard))
        problems.push(`${record.file}: its Guard names ${guard}, which is not a file`);
      else if (!new RegExp(`\\b${record.id}\\b`).test(repo.read(guard)))
        problems.push(`${record.file}: its Guard ${guard} does not cite ${record.id}`);
    }
  }
  if (field(record, 'Class') !== undefined) {
    const linked = recordClasses(record);
    if (linked.length === 0) problems.push(`${record.file}: its Class line links no class in ${config.classes}`);
    for (const anchor of linked)
      if (!known.has(anchor)) problems.push(`${record.file}: Class names ${anchor}, which ${config.classes} lacks`);
  }
}

function checkLinks(repo, document, text, problems) {
  const linkText = prose(text).replace(/`[^`\n]*`/g, '');
  for (const match of linkText.matchAll(/\]\(<?([^)\s>]+)>?(?:\s+"[^"]*")?\)/g)) {
    const [target = '', anchor] = match[1].split('#');
    if (/^[a-z][a-z0-9+.-]*:/i.test(target)) continue;
    const resolved = target === '' ? document : target.startsWith('/') ? target.slice(1) : path.posix.join(path.posix.dirname(document), target);
    if (!repo.exists(resolved)) {
      problems.push(`${document}: links to ${target}, which does not exist`);
      continue;
    }
    if (anchor !== undefined && resolved.endsWith('.md') && !anchors(repo.read(resolved)).has(anchor))
      problems.push(`${document}: links to ${target || document}#${anchor}, which has no such heading`);
  }
}

function check(repo) {
  const { config } = repo;
  const problems = [];
  if (!config.configFile && !repo.exists(config.decisions) && !repo.exists(config.bugs))
    throw new UsageError('agent-records: this repository keeps no records yet; run agent-records init to start.');

  for (const folder of Object.keys(FIELDS)) {
    const readmeFile = `${config[folder]}/README.md`;
    if (!repo.exists(readmeFile)) problems.push(`${readmeFile}: missing; run agent-records init`);
    else if (!indexSection(repo.read(readmeFile)))
      problems.push(`${readmeFile}: has no "## Index" heading for agent-records index to fill in`);
  }
  const { classes, missing } = readClasses(repo);
  if (missing) problems.push(`${config.classes}: missing; run agent-records init`);
  const known = new Set(classes.map((bugClass) => bugClass.anchor));
  for (const { heading, text } of classes)
    if ((text.match(RECORDS_LINE) ?? []).length !== 1)
      problems.push(`${config.classes}: "${heading}" needs exactly one line starting "Records:"`);

  const records = new Map();
  const repoFiles = repo.files();
  const documents = new Set([config.entry, ...config.documents]);
  if (config.router) documents.add(config.router);
  if (!missing) documents.add(config.classes);
  for (const folder of Object.keys(FIELDS)) {
    const dir = config[folder];
    if (!repo.exists(dir)) continue;
    documents.add(`${dir}/README.md`);
    const special = new Set(['README.md', path.posix.basename(config.classes)]);
    for (const name of readdirSync(repo.abs(dir)))
      if (name.endsWith('.md') && !special.has(name) && !RECORD_FILE.test(name))
        problems.push(`${dir}/${name}: not named NNNN-kebab-case-title.md, so no tool reads it`);
    for (const record of readRecords(repo, folder)) {
      if (records.has(record.id)) problems.push(`${record.file}: ${record.id} is used twice`);
      records.set(record.id, record);
      documents.add(record.file);
      checkRecord(repo, record, known, repoFiles, problems);
    }
  }

  for (const [file, text] of generated(repo))
    if (repo.read(file) !== text) problems.push(`${file}: out of date; run agent-records index`);

  // Every topic file says what it covers, and the router links it.
  const router = config.router ?? config.entry;
  const routerText = repo.exists(router) ? repo.read(router) : '';
  for (const topic of readTopics(repo)) {
    documents.add(topic.file);
    if (!topic.doc.fields.has('Applies to')) problems.push(`${topic.file}: missing the "Applies to" line`);
    if (!routerText.includes(path.posix.relative(path.posix.dirname(router), topic.file)))
      problems.push(`${router}: does not name ${topic.file}, so no agent is routed to it`);
    if (config.budgets.topic) problems.push(...overBudget(topic.file, topic.doc.text, config.budgets.topic));
  }
  if (config.budgets.entry && repo.exists(config.entry))
    problems.push(...overBudget(config.entry, repo.read(config.entry), config.budgets.entry));

  // A Guard that is not a file was reported above; only files are read for citations.
  const citers = new Set([...listFiles(repo, config.citers), ...[...records.values()].flatMap(guards).filter(repo.isFile)]);
  for (const document of [...documents, ...citers]) {
    if (!repo.isFile(document)) {
      if (documents.has(document)) problems.push(`${document}: listed in the config but not a file`);
      continue;
    }
    const raw = repo.read(document);
    const markdown = document.endsWith('.md');
    const text = markdown ? prose(raw) : raw;
    for (const match of text.matchAll(/\b([BD]\d{4})\b/g))
      if (!records.has(match[1])) problems.push(`${document}: cites ${match[1]}, which has no record`);
    if (markdown) checkLinks(repo, document, raw, problems);
  }

  if (problems.length > 0) {
    console.error(`Records check failed:\n${problems.map((problem) => `  ${problem}`).join('\n')}`);
    process.exitCode = 1;
  }
}

// --- templates, new and init ---------------------------------------------------

const TEMPLATES = {
  decisions: `# NNNN. Title in the imperative

- **Status:** Active | Proposed (not yet confirmed by the owner) | Superseded by [NNNN](NNNN-slug.md)
- **Date:** YYYY-MM-DD
- **Decided by:** the owner | agreed in review | the implementer, accepted by the owner | the implementer, not yet confirmed by the owner
- **Where:** PR #n; the guidance section that holds the rule
- **Area:** the files the decision governs, each in backticks, when it governs particular files

## Context

The problem or constraint that forced a choice.

## Decision

What was chosen, stated as a rule.

## Rejected alternatives

- **Alternative:** why it lost.

## Revisit when

The condition that would reopen the decision, or "No planned revisit."
`,
  bugs: `# NNNN. What went wrong, in a few words

- **Found:** YYYY-MM-DD, in PR #n (review, audit, deployment, or the owner)
- **Fixed in:** PR #n
- **Area:** the files or folders involved, each in backticks
- **Rule:** the guidance section that now prevents it
- **Class:** optional; the class it belongs to, as a link to its heading in the classes file
- **Guard:** optional; the checks that fail when the cause comes back, each in backticks and citing this record's ID

## Symptom

What a user or developer saw.

## Cause

The mechanism, precisely enough that someone could recognise it elsewhere.

## Fix

What changed, and why that fix won over the obvious alternative.

## How to avoid it

The general rule, in a sentence or two. \`agent-records\` prints it as the record's lesson.
`,
};

function readme(folder) {
  const intro =
    folder === 'decisions'
      ? `# Decision records

One file per decision: what was decided, why, and which alternatives were rejected. The rules themselves live in the agent guidance; these records hold the history behind them, so an agent does not re-propose a rejected option or undo a choice without knowing why it was made.

Read a record before proposing an alternative to anything the guidance states as decided. Do not propose an alternative a record lists as rejected unless its "Revisit when" condition has come true or the owner asks.

Never rewrite an accepted record to say something new: set its Status to "Superseded by" with a link to the new record, and write the new one. Small corrections (a typo, a broken link, a PR number) can be edited in place.`
      : `# Bug records

One file per bug whose cause was not obvious from its symptom: what went wrong, the mechanism, how it was fixed, and the rule it produced. The rules themselves live in the agent guidance; these records keep the incident, so an agent can recognise the same trap elsewhere and does not "simplify" a fix back into the bug.

Before changing code a record's Area names, read the record, unless its Guard line names a check that fails when its cause comes back; read a guarded record before changing or disabling that check, or when it fails. \`agent-records <files>\` lists them.`;
  return `${intro}

## Format

Create a record with \`agent-records new ${folder === 'decisions' ? 'decision' : 'bug'} <title>\`, which numbers it and fills in this template:

\`\`\`markdown
${TEMPLATES[folder]}\`\`\`

Then run \`agent-records index\`.

## Index
`;
}

const CLASSES_TEMPLATE = `# Bug classes

The kinds of bug that have come back more than once. Each class says how to recognise it and what the fixes had in common; its records hold the incidents. Check a change against every class before opening a pull request.

A bug record joins a class with a \`Class\` line that links its heading here. The record lists are generated by \`agent-records index\`. Add a class when a second bug of one kind arrives, and tag both records.
`;

function today() {
  return new Date().toISOString().slice(0, 10);
}

function newRecord(repo, kind, words) {
  const folder = { bug: 'bugs', decision: 'decisions' }[kind];
  if (!folder) throw new UsageError('agent-records: usage: agent-records new bug|decision <title...>');
  const title = words.join(' ').trim();
  if (!title) throw new UsageError('agent-records: give the record a title.');
  const dir = repo.config[folder];
  if (!repo.exists(dir)) throw new UsageError(`agent-records: ${dir} does not exist; run agent-records init first.`);
  const numbers = readdirSync(repo.abs(dir)).flatMap((name) => RECORD_FILE.exec(name)?.[1] ?? []).map(Number);
  const number = String(Math.max(0, ...numbers) + 1).padStart(4, '0');
  const fileSlug = title.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '').slice(0, 72).replace(/-$/, '');
  const file = `${dir}/${number}-${fileSlug || 'record'}.md`;
  // The folder README's template is the project's one copy; the built-in one serves only a
  // README without a template block.
  const readmeFile = `${dir}/README.md`;
  const template = (repo.exists(readmeFile) && /^```markdown\n([\s\S]*?)^```/m.exec(repo.read(readmeFile))?.[1]) || TEMPLATES[folder];
  const [, ...rest] = template.split('\n');
  const body = [`# ${number}. ${title}`, ...rest].join('\n').replace('YYYY-MM-DD', today());
  writeFileSync(repo.abs(file), body);
  console.log(file);
}

function init(repo) {
  const { config } = repo;
  const created = [];
  const write = (file, text) => {
    if (repo.exists(file)) return;
    mkdirSync(path.dirname(repo.abs(file)), { recursive: true });
    writeFileSync(repo.abs(file), text);
    created.push(file);
  };
  if (!config.configFile) {
    const { router, ...rest } = DEFAULTS;
    write(CONFIG_FILE, `${JSON.stringify({ ...rest, ...(router ? { router } : {}) }, null, 2)}\n`);
  }
  for (const folder of Object.keys(FIELDS)) write(`${config[folder]}/README.md`, readme(folder));
  write(config.classes, CLASSES_TEMPLATE);
  // Index only what init itself wrote, so it never changes a file the project already had.
  writeIndexes(repo, created);
  console.log(created.length > 0 ? `Created:\n${created.map((file) => `  ${file}`).join('\n')}` : 'Nothing to create.');
  console.log(
    'Next: name the records policy in the agent guidance, run `agent-records check` from the project check and `agent-records staged` from the pre-commit hook, each skipped with a message where the command is not installed. See the records skill, "Wire it into the project".',
  );
}

// --- main ----------------------------------------------------------------------

function main(argv) {
  // Everything after `--` is a word, never a command or an option.
  const args = [];
  let configPath;
  let afterDashes = -1;
  for (let i = 0; i < argv.length; i++) {
    if (afterDashes < 0 && argv[i] === '--') afterDashes = args.length;
    else if (afterDashes < 0 && argv[i] === '--config') {
      configPath = argv[++i];
      if (configPath === undefined) throw new UsageError('agent-records: --config needs a file.');
    } else if (afterDashes < 0 && (argv[i] === '-h' || argv[i] === '--help')) {
      console.log(readFileSync(new URL(import.meta.url), 'utf8').split('\n').slice(1, 20).map((line) => line.replace(/^\/\/ ?/, '')).join('\n'));
      return;
    } else args.push(argv[i]);
  }
  const root = repoRoot();
  const repo = makeRepo(root, loadConfig(root, configPath));
  const [command, ...rest] = afterDashes === 0 ? [undefined, ...args] : args;
  if (command === undefined && args.length > 0) return lookup(repo, args);
  if (command === undefined) throw new UsageError('agent-records: name the files to look up, or a command; see agent-records --help.');
  if (command === 'check') return check(repo);
  if (command === 'index') return writeIndexes(repo);
  if (command === 'staged') return staged(repo);
  if (command === 'init') return init(repo);
  if (command === 'new') return newRecord(repo, rest[0], rest.slice(1));
  return lookup(repo, args);
}

try {
  main(process.argv.slice(2));
} catch (error) {
  if (!(error instanceof UsageError)) throw error;
  console.error(error.message);
  process.exitCode = 2;
}
