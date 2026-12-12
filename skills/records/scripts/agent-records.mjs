#!/usr/bin/env node
// agent-records: decision and bug records for a repository's agent guidance.
// See ../SKILL.md. Dependency-free; needs Node.js 20 or later.
//
//   agent-records <paths...>        For these files: the topic files whose rules cover them, the
//                                   active decisions that govern them, and the bug records that
//                                   name them. Includes ~/.agents/ topics and live rule text.
//   agent-records check             Fail when a record, class, index, link, anchor, cited ID or
//                                   budget is wrong. Also checks configured labels and tags.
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
import { homedir } from 'node:os';
import path from 'node:path';
import { PRINCIPLES } from './principles.mjs';

const CONFIG_FILE = '.agents/records.json';
const DEFAULTS = {
  entry: 'AGENTS.md',
  router: null,
  topics: 'docs/agents',
  decisions: 'docs/decisions',
  bugs: 'docs/bugs',
  classes: 'docs/bugs/classes.md',
  documents: [],
  tagged: {},
  ruleRecords: [],
  codeReferences: [],
  citers: [],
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
    return projectConfig({ ...DEFAULTS, configFile: null });
  }
  let parsed;
  try {
    parsed = JSON.parse(readFileSync(file, 'utf8'));
  } catch (error) {
    throw new UsageError(`agent-records: ${file} is not valid JSON: ${error.message}`);
  }
  // Older projects can migrate their class descriptions and settings in the same change.
  const oldKeys = ['guards', 'guardRequirements'];
  const unknown = Object.keys(parsed).filter((key) => !Object.hasOwn(DEFAULTS, key) && !oldKeys.includes(key) && !key.startsWith('$'));
  if (unknown.length > 0) throw new UsageError(`agent-records: ${file} has unknown keys: ${unknown.join(', ')}`);
  const retired = oldKeys.filter((key) => Object.hasOwn(parsed, key));
  if (parsed.budgets?.topic !== undefined) retired.push('budgets.topic');
  if (parsed.budgets?.entry?.bullet !== undefined) retired.push('budgets.entry.bullet');
  if (retired.length) console.error(`agent-records: remove unused settings from ${file}: ${retired.join(', ')}`);
  return projectConfig({ ...DEFAULTS, ...parsed, configFile: file, legacy: retired.length > 0 });
}

// Git keys are relative to the project root. Keep typed filesystem paths separate.
function projectPath(...parts) {
  return path.posix.join(...parts).replace(/\/$/, '');
}

function projectConfig(config) {
  for (const key of ['entry', 'topics', 'bugs', 'decisions', 'classes', 'router'])
    if (config[key]) config[key] = projectPath(config[key]);
  config.documents = config.documents.map((file) => projectPath(file));
  const tagged = Object.create(null);
  for (const [name, scope] of Object.entries(config.tagged)) {
    const file = projectPath(name);
    if (Object.hasOwn(tagged, file)) throw new UsageError(`agent-records: duplicate tagged path ${file}`);
    tagged[file] = scope;
  }
  config.tagged = tagged;
  for (const key of ['ruleRecords', 'codeReferences', 'citers']) config[key] = selector(config[key]);
  return config;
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
  return { root, config, abs, exists, isFile, read, files };
}

// --- parsing -----------------------------------------------------------------

function normalizeLines(text) {
  return text.replace(/\r\n?/g, '\n');
}

/**
 * A record or topic file, parsed once so that lookup, index and check all read the same thing.
 * The header is the text before the first `## ` heading: its `# ` title and its
 * `- **Field:** value` lines, where an indented line continues the field above it. Any other
 * header line is kept in `unread`, and check() reports it, because no reader would see it.
 */
function parseDoc(raw) {
  const text = normalizeLines(raw);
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
  return { title, fields, sections, unread };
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
function selector(patterns) {
  const rules = patterns.map((pattern) => {
    const exclude = pattern.startsWith('!');
    return { exclude, regex: globRegex(projectPath(exclude ? pattern.slice(1) : pattern)) };
  });
  return (file) => {
    let selected = false;
    for (const { exclude, regex } of rules)
      if (regex.test(file)) selected = !exclude;
    return selected;
  };
}

/** Markdown outside fenced code blocks, where templates keep placeholder links and IDs. */
function prose(text) {
  let fence;
  return normalizeLines(text).split('\n').map((line) => {
    const marker = /^ {0,3}(`{3,}|~{3,})(.*)$/.exec(line);
    if (fence) {
      if (marker && marker[1].startsWith(fence) && !marker[2].trim()) fence = undefined;
      return '';
    }
    if (!marker || (marker[1][0] === '`' && marker[2].includes('`'))) return line;
    fence = marker[1];
    return '';
  }).join('\n');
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
      const file = projectPath(dir, name);
      const doc = parseDoc(repo.read(file));
      const title = /^\d{4}\. (.+)$/.exec(doc.title ?? '')?.[1] ?? name;
      return { id: FIELDS[folder].prefix + name.slice(0, 4), file, title, doc, folder };
    });
}

function topicName(name) {
  return name.endsWith('.md') && name !== 'README.md';
}

function readTopics(repo, shared = false) {
  const dir = shared ? '~/.agents' : repo.config.topics;
  if (!dir) return [];
  const folder = shared ? path.join(homedir(), '.agents') : repo.abs(dir);
  if (!existsSync(folder) || !statSync(folder).isDirectory()) return [];
  return readdirSync(folder)
    .filter((name) => topicName(name) && (!shared || name !== 'AGENTS.md'))
    .filter((name) => {
      const file = path.join(folder, name);
      return existsSync(file) && statSync(file).isFile();
    })
    .sort()
    .map((name) => {
      const doc = parseDoc(readFileSync(path.join(folder, name), 'utf8'));
      return { file: projectPath(dir, name), title: doc.title ?? name, doc, areas: backticked(doc.fields.get('Applies to')) };
    });
}

function readClasses(repo) {
  const file = repo.config.classes;
  if (!repo.exists(file)) return { preamble: '', classes: [], missing: true };
  const sections = repo.read(file).split(/^(?=## )/m);
  const preamble = sections[0].startsWith('## ') ? '' : sections.shift();
  const classes = sections.map((text) => {
    const heading = /^## (.+)$/m.exec(text)?.[1] ?? '';
    return { anchor: slug(heading), heading, text };
  });
  return { preamble, classes, missing: false };
}

const field = (record, name) => record.doc.fields.get(name);
const areas = (record) => backticked(field(record, 'Area'));
const superseded = (record) => Boolean(field(record, 'Status')?.startsWith('Superseded'));
function recordClasses(record) {
  const line = field(record, 'Class');
  if (line === undefined || line.startsWith('none;')) return undefined;
  return [...line.matchAll(/\]\([^)#]*#([^)]+)\)/g)].map((match) => match[1]);
}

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

function checkTags(repo, guidance, problems) {
  for (const [file, { except = [], only }] of Object.entries(guidance.tagged)) {
    const document = guidance.files.get(file);
    if (!document) {
      problems.push(`${file}: tagged guidance is not a file`);
      continue;
    }
    const headings = new Set();
    let section = '';
    for (const [index, raw] of document.text.split('\n').entries()) {
      const line = raw.trimEnd();
      const heading = /^#{1,2} (.+)$/.exec(line);
      if (heading) {
        section = heading[1];
        headings.add(section);
      }
      if (only ? !only.includes(section) : except.includes(section)) continue;
      if (!line.startsWith('- **') || line.startsWith('- **Applies to:**')) continue;
      if (file === repo.config.entry && line.startsWith('- **[')) continue;
      const tag = /\(Principle: ([^)]+)\)$/.exec(line);
      if (!PRINCIPLES.includes(tag?.[1]) || line.split('(Principle:').length !== 2)
        problems.push(`${file}:${index + 1}: end the rule with exactly one (Principle: <slug>) from ${PRINCIPLES.join(', ')}`);
    }
    for (const name of [...except, ...(only ?? [])])
      if (!headings.has(name)) problems.push(`${file}: tagged guidance lacks heading "${name}"`);
  }
}

// Topic paths name rules. Other files, including the seeds that installers copy,
// can appear as data in a program. A following label makes them citations.
function checkCodeReferences(repo, file, guidance, projectFiles, problems) {
  const reference = /(?<![\w./-])([\w./-]+\.md)\b(?: "([^"\n]+)"|(?:'s|[:,]|\s)\s?\(?['"‘“])?/g;
  for (const [index, line] of repo.read(file).split('\n').entries()) {
    for (const match of line.matchAll(reference)) {
      const [whole, target, label] = match;
      if (whole === target && path.posix.dirname(target) !== repo.config.topics) continue;
      const before = line[match.index - 1];
      if (/^['"]$/.test(before) && before === line[match.index + target.length]) continue;
      const at = file + ':' + (index + 1) + ': ';
      if (!guidance.files.has(target)) {
        const sameName = guidance.names.has(path.posix.basename(target));
        const otherDocument = target.includes('/') && projectFiles.has(target);
        if (guidance.isGuidance(target) || (sameName && !otherDocument))
          problems.push(at + 'use the full guidance path and label for ' + target);
      } else if (label !== undefined) {
        const { problem } = resolveLabel(guidance, target, label);
        if (problem) problems.push(at + problem);
      } else {
        problems.push(at + 'write ' + target + ' "<bold label or heading>"');
      }
    }
  }
}

function labels(text) {
  return [...text.replace(/^# .*$/m, '').matchAll(/^(?:- \*\*(.+?)\*\*.*|#{1,6} (.+))$/gm)]
    .map(([line, bold, heading]) => ({ line, key: labelKey(bold ?? heading) }));
}

function projectGuidance(repo, topics, repoFiles) {
  const tagged = { ...repo.config.tagged };
  const patterns = [];
  for (const [pattern, scope] of Object.entries(repo.config.tagged)) {
    if (!/[*?]/.test(pattern)) continue;
    delete tagged[pattern];
    const regex = globRegex(pattern);
    patterns.push(regex);
    repoFiles ??= repo.files();
    for (const file of repoFiles)
      if (regex.test(file)) tagged[file] ??= scope;
  }
  const paths = new Set([repo.config.entry, ...topics.map((topic) => topic.file), ...Object.keys(tagged)]);
  const files = new Map();
  for (const file of paths) {
    if (!repo.isFile(file)) continue;
    const text = prose(repo.read(file));
    files.set(file, { text, labels: labels(text) });
  }
  const names = new Set([...paths].map((file) => path.posix.basename(file)));
  // A citation can outlive the file that matched a pattern.
  const isGuidance = (file) => paths.has(file) || patterns.some((regex) => regex.test(file)) ||
    (topicName(path.posix.basename(file)) && path.posix.dirname(file) === repo.config.topics);
  return { files, names, isGuidance, tagged };
}

function labelKey(label) {
  return label.replace(/[‘’“”'"]/g, '"').trim().replace(/[\s\p{P}]+$/u, '');
}

// A complete label wins over another rule that starts with the same words.
function resolveLabel(guidance, file, label) {
  const candidates = guidance.files.get(file)?.labels;
  if (!candidates) return { problem: `${file} is not a file` };
  const key = labelKey(label);
  const exact = candidates.filter((item) => item.key === key);
  const hits = exact.length ? exact : candidates.filter((item) =>
    item.key.startsWith(key) && /^[\s\p{P}]/u.test(item.key.slice(key.length)));
  if (!key || !hits.length) return { problem: '"' + label + '" names no bold label or heading in ' + file };
  if (hits.length !== 1) return { problem: '"' + label + '" names ' + hits.length + ' labels in ' + file + '. Quote more of one.' };
  return { line: hits[0].line.replace(/\[([^\]]+)\]\([^)]+\)/g, '$1').replaceAll('**', '') };
}

// Code is opaque to both readers. Keep offsets so a quoted label retains its original spelling.
function* references(document, text) {
  const visible = prose(text).replace(/(?<!`)(`+)(?!`).*?(?<!`)\1(?!`)/g, (code) => ' '.repeat(code.length));
  // Match the destination even when the caption spans lines or contains brackets.
  const tokens = /(?:\[[^\]]*)?\]\(<?([^)\s>]+)>?(?:\s+"[^"]*")?\)|[()"]/g;
  for (const match of visible.matchAll(tokens)) {
    if (!match[1]) yield { token: match[0], index: match.index };
    else {
      const [target, anchor] = match[1].split('#');
      yield { target, anchor, resolved: linkTarget(document, target) };
    }
  }
}

// Consume links and labels together. Historical parentheses can contain both.
function ruleForBug(record, guidance) {
  const rule = field(record, 'Rule') ?? '';
  const lines = [`Rule: ${rule || 'missing'}`];
  const problems = [];
  let file;
  let depth = 0;
  let needsLabel = false;
  let start;
  const normalized = rule.replace(/[“”]/g, '"');
  for (const { token, index, resolved } of references(record.file, normalized)) {
    if (start !== undefined) {
      if (token !== '"') continue;
      const { line, problem } = resolveLabel(guidance, file, rule.slice(start, index));
      if (problem) problems.push(problem);
      else lines.push(`${file}: ${line}`);
      needsLabel = false;
      start = undefined;
    } else if (token === '(') depth++;
    else if (token === ')') depth = Math.max(0, depth - 1);
    else if (depth) continue;
    else if (resolved) {
      if (needsLabel) problems.push(`quotes no label after its link to ${file}`);
      file = guidance.isGuidance(resolved) ? resolved : undefined;
      needsLabel = Boolean(file);
    } else if (file) {
      start = index + 1;
    }
  }
  if (start !== undefined) problems.push('has an unmatched quote');
  else if (needsLabel) problems.push(`quotes no label after its link to ${file}`);
  if (lines.length === 1 && !problems.length) problems.push('links no guidance file');
  const lesson = record.doc.sections.get('How to avoid it');
  if (lesson && problems.length) lines.push(`Lesson: ${lesson.replace(/\[([^\]]+)\]\([^)]+\)/g, '$1')}`);
  return { lines, problems };
}

function linkTarget(document, target) {
  if (!target) return document;
  return target.startsWith('/') ? projectPath(target.slice(1)) : projectPath(path.posix.dirname(document), target);
}

function printRecords(found, guidance) {
  for (const { item, named } of found) {
    console.log(`  ${item.id} ${item.title} (${which(named)})`);
    console.log(`        ${item.file}`);
    if (item.folder === 'bugs') {
      for (const line of ruleForBug(item, guidance).lines) console.log(`        ${line}`);
      if (field(item, 'Class')) console.log(`        Class: ${field(item, 'Class')}`);
    }
  }
}

function lookup(repo, args) {
  const files = typedFiles(repo, args);
  const local = readTopics(repo);
  const topics = matching([...local, ...readTopics(repo, true)], (topic) => topic.areas, files);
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
    printRecords(decisions);
  }
  if (bugs.length > 0) {
    console.log('Bug records for them. Read their rules and class guards. Open the record when those leave a question:');
    printRecords(bugs, projectGuidance(repo, local));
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
  return /^Superseded by \[[^\]]+\]\([^)]+\)/.exec(value)?.[0] ?? STATUS.exec(value)?.[0] ?? value;
}

/** Each generated file with the content it should have: the index tables and the class lists. */
function generated(repo) {
  const files = new Map();
  for (const folder of Object.keys(FIELDS)) {
    const file = projectPath(repo.config[folder], 'README.md');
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
        .filter((record) => recordClasses(record)?.includes(anchor))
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
  for (const name of ['Symptom', 'Cause', 'Fix'])
    if (!record.doc.sections.has(name)) problems.push(`${record.file}: has no "${name}" section`);

  const linked = recordClasses(record);
  if (linked !== undefined) {
    if (linked.length === 0) problems.push(`${record.file}: its Class line links no class in ${config.classes}. Link one or write "none; no class fits"`);
    for (const anchor of linked)
      if (!known.has(anchor)) problems.push(`${record.file}: Class names ${anchor}, which ${config.classes} lacks`);
  }
}

function checkLinks(repo, document, text, problems) {
  for (const { target, anchor, resolved } of references(document, text)) {
    if (!resolved || /^[a-z][a-z0-9+.-]*:/i.test(target)) continue;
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
    const readmeFile = projectPath(config[folder], 'README.md');
    if (!repo.exists(readmeFile)) problems.push(`${readmeFile}: missing; run agent-records init`);
    else if (!indexSection(repo.read(readmeFile)))
      problems.push(`${readmeFile}: has no "## Index" heading for agent-records index to fill in`);
  }
  const { classes, missing } = readClasses(repo);
  if (missing) problems.push(`${config.classes}: missing; run agent-records init`);
  const known = new Set(classes.map((bugClass) => bugClass.anchor));
  for (const { heading, text } of classes) {
    if ((text.match(RECORDS_LINE) ?? []).length !== 1)
      problems.push(`${config.classes}: "${heading}" needs exactly one line starting "Records:"`);
    const guards = text.match(/^Its guard:.*$/gm) ?? [];
    if (guards.length !== 1 || !guards[0].slice('Its guard:'.length).trim()) {
      const message = `${config.classes}: "${heading}" needs one nonempty "Its guard:" line. Say what prevents the class or what still needs review.`;
      if (config.legacy && !guards.length) console.error(message);
      else problems.push(message);
    }
  }

  const records = new Map();
  const repoFiles = repo.files();
  const documents = new Set([config.entry, ...config.documents]);
  if (config.router) documents.add(config.router);
  if (!missing) documents.add(config.classes);
  for (const folder of Object.keys(FIELDS)) {
    const dir = config[folder];
    if (!repo.exists(dir)) continue;
    documents.add(projectPath(dir, 'README.md'));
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

  const router = config.router ?? config.entry;
  const routerText = repo.exists(router) ? repo.read(router) : '';
  const topics = readTopics(repo);
  const guidance = projectGuidance(repo, topics, repoFiles);
  for (const record of records.values()) {
    if (record.folder !== 'bugs' || !config.ruleRecords(record.file)) continue;
    for (const problem of ruleForBug(record, guidance).problems)
      problems.push(`${record.file}: its Rule line ${problem}`);
  }
  // Every topic file says what it covers, and the router links it.
  for (const topic of topics) {
    documents.add(topic.file);
    if (!topic.doc.fields.has('Applies to')) problems.push(`${topic.file}: missing the "Applies to" line`);
    if (!routerText.includes(path.posix.relative(path.posix.dirname(router), topic.file)))
      problems.push(`${router}: does not name ${topic.file}, so no agent is routed to it`);
  }
  checkTags(repo, guidance, problems);
  const sources = repoFiles.filter(config.codeReferences);
  if (sources.length) {
    const projectFiles = new Set(repoFiles);
    for (const file of sources)
      if (repo.isFile(file))
        checkCodeReferences(repo, file, guidance, projectFiles, problems);
  }
  const limit = config.budgets.entry?.file;
  if (limit && repo.isFile(config.entry)) {
    const size = Buffer.byteLength(repo.read(config.entry));
    if (size > limit) problems.push(`${config.entry}: ${size} bytes, over its ${limit}-byte budget. Move a section into a topic file.`);
  }

  const citers = repoFiles.filter(config.citers);
  for (const document of new Set([...documents, ...citers])) {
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

- **Status:** Active | Active, amends [NNNN](NNNN-slug.md) | Active, amended by [NNNN](NNNN-slug.md): what changed | Proposed (not yet confirmed by the owner) | Superseded by [NNNN](NNNN-slug.md)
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
- **Rule:** link the guidance file, then quote each rule label there in double quotes
- **Class:** optional, a link to the class heading or "none; no class fits" after checking

## Symptom

What a user or developer saw.

## Cause

The mechanism, precisely enough that someone could recognise it elsewhere.

## Fix

What changed, why it addresses the cause, and what remains to check.
`,
};

function readme(folder) {
  const intro =
    folder === 'decisions'
      ? `# Decision records

One file per decision: what was decided, why, and which alternatives were rejected. The rules themselves live in the agent guidance; these records hold the history behind them, so an agent does not re-propose a rejected option or undo a choice without knowing why it was made.

Read a record before proposing an alternative to anything the guidance states as decided. Do not propose an alternative a record lists as rejected unless its "Revisit when" condition has come true or the owner asks.

Keep the accepted decision as history. Link its replacement with "Superseded by", or link a partial change with "amended by" and link back with "amends" in the new record. Small corrections (a typo, a broken link, a PR number) can be edited in place.`
      : `# Bug records

One file per bug whose cause was not obvious from its symptom: what went wrong, the mechanism, how it was fixed, and the rule it produced. The rules themselves live in the agent guidance; these records keep the incident, so an agent can recognise the same trap elsewhere and does not "simplify" a fix back into the bug.

Before changing code a record's Area names, read the rule and class guard that apply to it. Find them with \`agent-records <files>\`. Read the full record when those leave a question.`;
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

A bug record joins a class with a \`Class\` line that links its heading here. Give each class one "Its guard:" line naming what prevents it or what still needs review, and one "Records:" line. The record lists are generated by \`agent-records index\`. Add a class when a second bug of one kind arrives, and tag both records.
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
  const file = projectPath(dir, `${number}-${fileSlug || 'record'}.md`);
  // The folder README's template is the project's one copy; the built-in one serves only a
  // README without a template block.
  const readmeFile = projectPath(dir, 'README.md');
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
  for (const folder of Object.keys(FIELDS)) write(projectPath(config[folder], 'README.md'), readme(folder));
  write(config.classes, CLASSES_TEMPLATE);
  // Index only what init itself wrote, so it never changes a file the project already had.
  writeIndexes(repo, created);
  console.log(created.length > 0 ? `Created:\n${created.map((file) => `  ${file}`).join('\n')}` : 'Nothing to create.');
  console.log(
    'Next: name the records policy in the agent guidance, and run `agent-records check` from the project check. Skip it with a message where the command is not installed. See the records skill, "Wire it into the project".',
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
      console.log(readFileSync(new URL(import.meta.url), 'utf8').split(/\r?\n\r?\n/, 1)[0].split('\n').slice(1).map((line) => line.replace(/^\/\/ ?/, '')).join('\n'));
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
  if (command === 'staged') return console.error('agent-records: remove the retired `agent-records staged` call from the pre-commit hook.');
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
