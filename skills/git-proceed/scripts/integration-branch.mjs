#!/usr/bin/env node
// integration-branch: finds, creates, and merges into a repository's
// integration branch, the branch agents merge their own pull requests into so
// that a person merges only one pull request into the default branch.
//
// The integration branch's state lives on GitHub, so every agent and clone sees
// the same thing: the open pull request titled "Integration: <summary>" from an
// "integration/..." branch into the default branch, and the comments this tool leaves
// on it. It runs git and gh-agent; it never pushes to a branch whose name does
// not start with "integration/", and never merges into the default branch.
import { spawnSync } from 'node:child_process';
import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';

const TITLE_PREFIX = 'Integration: ';
const BRANCH_PATTERN = /^integration\/(\d{4}-\d{2}-\d{2})-(\d+)$/;
const START_SUBJECT = 'Start integration branch';
const COMMENT_PREFIX = 'integration-branch:';
const TASK_MARKER = 'Integration branch:';
const MAX_BUFFER = 64 * 1024 * 1024;
// The sweep finds stranded pull requests by their base or marker line; it
// looks up only recent integration pull requests for their old tips (the
// rebase hint) and for commits that landed after a merge.
const RECENT_INTEGRATION_PULLS = 5;

const EXIT_FAILED = 1;
const EXIT_USAGE = 2;
const EXIT_NOT_APPLICABLE = 4;
const EXIT_RACED = 5;
const EXIT_CONFLICTS = 6;

const USAGE = `Usage: integration-branch <command> [args]

Commands:
  find              Print the active integration branch and its pull request (read-only).
  ensure            Find the active integration branch, or create it and its pull request.
                    Every call also moves task pull requests left on an old one.
  merge <number>    Squash-merge a task pull request into the active integration branch.
  rebase            Rebase the current task branch onto the active integration branch.
  sync              Rebase the integration branch onto the default branch when that moved.
  summary <title> <text>
                    Set the integration pull request's title and short version: what the
                    whole bundle changes, written for the person who merges it.
  note <text>       Add a note to the integration pull request's "What to watch".
  describe          Rewrite the integration pull request's title and description.

Exit status: 0 done, 1 failed, 2 usage, 3 gh-agent refused, 4 the flow does not
apply to this repository, 5 the integration pull request merged during the command,
6 the integration pull request conflicts with the default branch (run sync).`;

class Failure extends Error {
  constructor(message, code = EXIT_FAILED) {
    super(message);
    this.code = code;
  }
}

function run(command, args, options = {}) {
  const result = spawnSync(command, args, {
    encoding: 'utf8',
    maxBuffer: MAX_BUFFER,
    ...options,
    env: { ...process.env, ...options.env }
  });
  if (result.error) throw new Failure(`${command} could not run: ${result.error.message}`);
  return result;
}

function git(args, options = {}) {
  const result = run('git', args, options);
  if (result.status !== 0 && !options.allowFailure) {
    throw new Failure(`git ${args.join(' ')} failed:\n${result.stderr.trim()}`);
  }
  return options.allowFailure ? result : result.stdout.trim();
}

function isAncestor(ancestor, descendant) {
  return git(['merge-base', '--is-ancestor', ancestor, descendant], { allowFailure: true }).status === 0;
}

function hasCommit(sha) {
  return git(['cat-file', '-e', `${sha}^{commit}`], { allowFailure: true }).status === 0;
}

function ghAgent(args) {
  const result = run('gh-agent', [...args, '--json']);
  if (result.status !== 0) {
    const code = result.status === 3 ? 3 : EXIT_FAILED;
    throw new Failure(`gh-agent ${args.join(' ')} failed:\n${(result.stderr || result.stdout).trim()}`, code);
  }
  return result.stdout.trim() ? JSON.parse(result.stdout) : null;
}

function withBodyFile(body, use) {
  const dir = mkdtempSync(path.join(tmpdir(), 'integration-branch-'));
  try {
    const file = path.join(dir, 'body.md');
    writeFileSync(file, body);
    return use(file);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

function say(message) {
  process.stderr.write(`integration-branch: ${message}\n`);
}

// --- Repository and pull requests --------------------------------------------

function repository() {
  const view = ghAgent(['repo', 'view']);
  const repo = view.repo;
  const reasons = [];
  if (!view.writable_by_agent) reasons.push('gh-agent cannot write to this repository');
  if (!repo.allow_squash_merge) reasons.push('the repository does not allow squash merges');
  // The owner's per-clone exemption from the Git guard's main rules, read the way the guard reads it.
  const exempt = git(['config', '--local', '--no-includes', '--type=bool', '--get', 'agents.allowMain'], { allowFailure: true });
  if (exempt.stdout.trim() === 'true') reasons.push("the owner exempted this clone from the Git guard's main rules");
  return { defaultBranch: repo.default_branch, fullName: repo.full_name, reasons };
}

function requireApplicable(repo) {
  if (repo.reasons.length) {
    throw new Failure(
      `the integration branch flow does not apply here: ${repo.reasons.join('; ')}. ` +
        'Open pull requests into the default branch instead.',
      EXIT_NOT_APPLICABLE
    );
  }
}

function viewPull(number, comments = false) {
  const out = ghAgent(['pr', 'view', String(number), ...(comments ? ['--comments'] : [])]);
  return { ...out.pull_request, comments: out.comments || [] };
}

function listPulls(state) {
  return ghAgent(['pr', 'list', '-s', state, '-L', '100']) || [];
}

function isIntegrationPull(pull, repo) {
  return (
    BRANCH_PATTERN.test(pull.head.ref) &&
    pull.base.ref === repo.defaultBranch &&
    pull.head.repo?.full_name === repo.fullName
  );
}

/** Integration pull requests in a state, oldest first; `newest` limits how many are looked up. */
function integrationPulls(repo, state, newest = Infinity) {
  return listPulls(state)
    .filter((summary) => summary.title.startsWith(TITLE_PREFIX))
    .slice(0, newest)
    .map((summary) => viewPull(summary.number))
    .filter((pull) => isIntegrationPull(pull, repo))
    .sort((a, b) => a.number - b.number);
}

function findActive(repo) {
  const open = integrationPulls(repo, 'open');
  if (open.length > 1) {
    say(
      `${open.length} integration pull requests are open; using the oldest, #${open[0].number}. ` +
        `Move the work on ${open.slice(1).map((pull) => `#${pull.number}`).join(', ')} into it.`
    );
  }
  return open[0] || null;
}

function requireActive(repo) {
  const active = findActive(repo);
  if (!active) throw new Failure('no integration branch is open; run `integration-branch ensure` first');
  return active;
}

function fetch(repo) {
  git([
    'fetch',
    '--quiet',
    'origin',
    `+refs/heads/${repo.defaultBranch}:refs/remotes/origin/${repo.defaultBranch}`,
    '+refs/heads/integration/*:refs/remotes/origin/integration/*'
  ]);
}

function comment(number, text) {
  ghAgent(['pr', 'comment', String(number), '--body', `${COMMENT_PREFIX} ${text}`]);
}

/** Lines this tool wrote on a pull request, without the prefix, oldest first. */
function toolComments(pull) {
  return pull.comments
    .filter((entry) => !entry.path && entry.body.startsWith(COMMENT_PREFIX))
    .map((entry) => entry.body.slice(COMMENT_PREFIX.length).trim());
}

function printActive(pull) {
  process.stdout.write(`${pull.head.ref} #${pull.number} ${pull.html_url}\n`);
}

// --- find and ensure ----------------------------------------------------------

function cmdFind() {
  const repo = repository();
  requireApplicable(repo);
  const active = findActive(repo);
  if (!active) {
    say('no integration branch is open');
    return EXIT_FAILED;
  }
  printActive(active);
  return 0;
}

function remoteIntegrationBranches() {
  return git(['ls-remote', '--heads', 'origin', 'refs/heads/integration/*'])
    .split('\n')
    .filter(Boolean)
    .map((line) => {
      const [sha, ref] = line.split('\t');
      return { sha, name: ref.replace('refs/heads/', '') };
    })
    .filter((branch) => BRANCH_PATTERN.test(branch.name));
}

/**
 * A branch another agent created from the current default branch but has not
 * opened a pull request for yet: its only commit is the start commit.
 */
function adoptableBranch(repo, branches) {
  const base = git(['rev-parse', `origin/${repo.defaultBranch}`]);
  return branches.find((branch) => {
    if (!hasCommit(branch.sha)) return false;
    const subject = git(['log', '-1', '--format=%s', branch.sha]);
    const parent = git(['rev-parse', `${branch.sha}^`], { allowFailure: true }).stdout.trim();
    return subject === START_SUBJECT && parent === base;
  });
}

/**
 * A name no branch has had: GitHub deletes a merged branch, and a reused name
 * would make the old pull request, its comments, and task markers look current.
 */
function today() {
  const date = new Date();
  return [date.getFullYear(), date.getMonth() + 1, date.getDate()]
    .map((part) => String(part).padStart(2, '0'))
    .join('-');
}

function nextName(branches, pastNames) {
  const day = today();
  const used = [...branches.map((branch) => branch.name), ...pastNames]
    .map((name) => name.match(BRANCH_PATTERN))
    .filter((match) => match[1] === day)
    .map((match) => Number(match[2]));
  return `integration/${day}-${used.length ? Math.max(...used) + 1 : 1}`;
}

/**
 * The empty commit that starts a branch. GitHub refuses a pull request with no
 * commits. Its dates come from the default branch's tip, so two agents that
 * start the same branch at once make the same commit.
 */
function startCommit(repo) {
  const base = `origin/${repo.defaultBranch}`;
  const date = git(['log', '-1', '--format=%cI', base]);
  return git(
    [
      'commit-tree',
      `${base}^{tree}`,
      '-p',
      base,
      '-m',
      START_SUBJECT,
      '-m',
      'integration-branch made this empty commit so the integration pull request can open.'
    ],
    { env: { GIT_AUTHOR_DATE: date, GIT_COMMITTER_DATE: date } }
  );
}

function remoteTip(name) {
  return git(['ls-remote', '--heads', 'origin', `refs/heads/${name}`]).split('\t')[0] || '';
}

/**
 * Pushes to an integration branch. Returns true when it landed, false when the
 * branch changed on GitHub meanwhile (another agent got there first), and
 * throws git's own error for any other refusal, such as a branch rule.
 */
function pushIntegration(name, args, expectedTip) {
  if (!BRANCH_PATTERN.test(name)) throw new Failure(`refusing to push ${name}: not an integration branch`);
  const result = git(['push', '--quiet', 'origin', ...args], { allowFailure: true });
  if (result.status === 0) return true;
  if (remoteTip(name) !== expectedTip) return false;
  throw new Failure(`GitHub refused the push to ${name}; stop and report:\n${result.stderr.trim()}`);
}

/**
 * Branch names of today's closed integration pull requests, the only ones a new
 * name could repeat. Titles describe the work, so each branch name comes from
 * its pull request; older titles still start with the name. The list is ordered
 * by when each pull request opened, not by its branch's date (an adopted branch
 * or another time zone breaks that link), so every listed one is read. This runs only
 * when a branch is created.
 */
function pastNamesToday() {
  const day = today();
  const names = [];
  for (const summary of listPulls('closed')) {
    if (!summary.title.startsWith(TITLE_PREFIX)) continue;
    const legacy = summary.title.slice(TITLE_PREFIX.length).split(' ')[0];
    const name = BRANCH_PATTERN.test(legacy) ? legacy : viewPull(summary.number).head.ref;
    const match = name.match(BRANCH_PATTERN);
    if (!match) continue;
    if (match[1] === day) names.push(name);
  }
  return names;
}

function createBranch(repo) {
  const pastNames = pastNamesToday();
  for (let attempt = 0; attempt < 3; attempt += 1) {
    fetch(repo);
    const branches = remoteIntegrationBranches();
    const adopt = adoptableBranch(repo, branches);
    if (adopt) return adopt.name;
    const name = nextName(branches, pastNames);
    const sha = startCommit(repo);
    if (pushIntegration(name, [`${sha}:refs/heads/${name}`], '')) return name;
    say(`could not create ${name}; another agent may have; looking again`);
  }
  throw new Failure('could not create an integration branch after three attempts');
}

function openIntegrationPull(repo, name) {
  const draft = { name, repo, merged: [], notes: [], summary: null, checks: 'none' };
  const created = withBodyFile(renderBody(draft), (file) =>
    ghAgent(['pr', 'create', '--head', name, '--base', repo.defaultBranch, '--title', renderTitle(draft), '--body-file', file])
  );
  return viewPull(created.pull_request.number);
}

/**
 * Moves open task pull requests left on an earlier integration branch to the
 * active one. Each pull request is brought to one end state, its base on the
 * active branch with a comment saying so, and each half is checked before it
 * is done: the comment goes first, so a pull request whose base is right
 * always has it. It runs on every `ensure` and keeps going past a failure, so
 * a later call finishes the job. A gh-agent refusal (exit 3) is reported, never
 * worked around, and does not stop the others.
 * Returns the failures.
 */
function sweep(repo, active) {
  const failures = [];
  const closed = integrationPulls(repo, 'closed', RECENT_INTEGRATION_PULLS);
  const oldHeads = new Map(closed.map((pull) => [pull.head.ref, pull.head.sha]));
  const target = active.head.ref;
  const moved = [];
  for (const summary of listPulls('open')) {
    if (summary.number === active.number || summary.title.startsWith(TITLE_PREFIX)) continue;
    const pull = viewPull(summary.number);
    const marker = (pull.body || '').match(/^Integration branch: `?(integration\/[\w.-]+)`?\s*$/m)?.[1];
    const onOldBranch = BRANCH_PATTERN.test(pull.base.ref) && pull.base.ref !== target;
    // GitHub moves a pull request to the default branch when its base branch is deleted.
    const movedToDefault = pull.base.ref === repo.defaultBranch && marker && marker !== target;
    if (!onOldBranch && !movedToDefault) continue;
    const oldBranch = onOldBranch ? pull.base.ref : marker;
    let step = 'tell';
    try {
      const told = toolComments(viewPull(pull.number, true)).some((line) => line.startsWith(`moved from \`${oldBranch}\` to \`${target}\``));
      if (!told) {
        const oldHead = oldHeads.get(oldBranch);
        comment(
          pull.number,
          `moved from \`${oldBranch}\` to \`${target}\`` +
            (oldHead ? `; the old base ended at ${oldHead}` : '') +
            '. Run `integration-branch rebase` on this branch before merging it.'
        );
      }
      step = 'move';
      ghAgent(['pr', 'edit', String(pull.number), '--base', target]);
      moved.push(pull.number);
    } catch (error) {
      if (!(error instanceof Failure)) throw error;
      // A refusal is reported, never retried another way; the other pull requests still move.
      failures.push({ refused: error.code === 3, text: `could not ${step} #${pull.number} (moving it to ${target}): ${error.message}` });
    }
  }
  if (moved.length) say(`moved ${moved.map((n) => `#${n}`).join(', ')} to ${active.head.ref}`);

  // A merge that landed on an old branch after the person merged it reached
  // neither the default branch nor the new branch.
  const branches = new Map(remoteIntegrationBranches().map((branch) => [branch.name, branch.sha]));
  const noted = new Set(toolComments(viewPull(active.number, true)));
  for (const pull of closed.filter((entry) => entry.merged)) {
    const now = branches.get(pull.head.ref);
    if (now && now !== pull.head.sha) {
      const message =
        `\`${pull.head.ref}\` gained commits after #${pull.number} merged (${pull.head.sha}..${now}). ` +
        `They are not in \`${repo.defaultBranch}\`. Carry them to \`${active.head.ref}\` in a new pull request.`;
      say(message);
      if (!noted.has(`note: ${message}`)) comment(active.number, `note: ${message}`);
    }
  }
  return failures;
}

function cmdEnsure() {
  const repo = repository();
  requireApplicable(repo);
  fetch(repo);
  let active = findActive(repo);
  if (!active) {
    const name = createBranch(repo);
    active = openIntegrationPull(repo, name);
    say(`opened #${active.number} from ${name}`);
    describe(repo, active.number);
  }
  const failures = sweep(repo, active);
  printActive(active);
  const conflict = reportConflict(repo, active.number);
  for (const failure of failures) say(failure.text);
  if (failures.some((failure) => failure.refused)) return 3;
  return failures.length ? EXIT_FAILED : conflict;
}

/** Exit status 6, with the next step, when the integration pull request conflicts with the default branch. */
function reportConflict(repo, number) {
  if (waitForMergeable(number).mergeable !== false) return 0;
  say(`the integration pull request #${number} conflicts with ${repo.defaultBranch}; run \`integration-branch sync\``);
  return EXIT_CONFLICTS;
}

// --- merge ----------------------------------------------------------------------

function waitForMergeable(number) {
  let pull = viewPull(number);
  for (let tries = 0; pull.mergeable === null && tries < 10; tries += 1) {
    spawnSync('sleep', ['2']);
    pull = viewPull(number);
  }
  return pull;
}

function cmdMerge(args) {
  const number = Number(args[0]);
  if (!Number.isInteger(number) || number <= 0) throw new Failure(USAGE, EXIT_USAGE);
  const repo = repository();
  requireApplicable(repo);
  const active = requireActive(repo);
  if (number === active.number) throw new Failure('a person merges the integration pull request, not this tool');
  const pull = waitForMergeable(number);
  if (pull.merged) {
    say(`#${number} is already merged`);
    return 0;
  }
  if (pull.base.ref !== active.head.ref) {
    throw new Failure(
      `#${number} targets ${pull.base.ref}, not the active integration branch ${active.head.ref}. ` +
        `Run \`integration-branch rebase\` on its branch, push, then \`gh-agent pr edit ${number} --base ${active.head.ref}\`.`
    );
  }
  if (pull.draft) throw new Failure(`#${number} is a draft; mark it ready with \`gh-agent pr ready ${number}\` first`);
  if (pull.mergeable === false) {
    throw new Failure(`#${number} conflicts with ${active.head.ref}; run \`integration-branch rebase\` on its branch, then push`);
  }

  const result = ghAgent(['pr', 'merge', String(number), '--method', 'squash']);
  const after = viewPull(active.number);
  if (after.state !== 'open') {
    fetch(repo);
    // Lost only if the person's merge did not include this squash commit.
    git(['fetch', '--quiet', 'origin', `refs/pull/${active.number}/head`], { allowFailure: true });
    if (after.merged && hasCommit(after.head.sha) && hasCommit(result.sha) && isAncestor(result.sha, after.head.sha)) {
      say(`#${number} landed on ${active.head.ref} just before the person merged #${active.number}, so it shipped with it`);
      return 0;
    }
    throw new Failure(
      `the integration pull request #${active.number} closed while #${number} was merging, so #${number}'s change ` +
        `(${result.sha}) is on ${active.head.ref} but not in ${repo.defaultBranch}. Run \`integration-branch ensure\`, ` +
        `then carry ${result.sha} to the new integration branch in a new pull request.`,
      EXIT_RACED
    );
  }
  comment(active.number, `merged #${number} (${result.sha})`);
  describe(repo, active.number);
  const checks = ghAgent(['pr', 'checks', String(active.number)]);
  say(`merged #${number} into ${active.head.ref}; the integration pull request's checks: ${checks.overall}`);
  printActive(after);
  return reportConflict(repo, active.number);
}

// --- rebase and sync --------------------------------------------------------------

/** Commits where an integration branch's history used to end. */
function knownOldHeads(repo, active) {
  const heads = [];
  // Every merged tip: a task can be cut from a branch many merges ago.
  for (const pull of integrationPulls(repo, 'closed')) {
    // GitHub keeps every pull request's head after its branch is deleted.
    if (!hasCommit(pull.head.sha)) git(['fetch', '--quiet', 'origin', `refs/pull/${pull.number}/head`], { allowFailure: true });
    heads.push(pull.head.sha);
  }
  for (const line of toolComments(viewPull(active.number, true))) {
    const sha = line.match(/^previous head ([0-9a-f]{40})$/)?.[1];
    if (sha) heads.push(sha);
  }
  return heads;
}

function cmdRebase() {
  const repo = repository();
  requireApplicable(repo);
  const active = requireActive(repo);
  fetch(repo);
  const branch = git(['symbolic-ref', '--short', '-q', 'HEAD'], { allowFailure: true }).stdout.trim();
  if (!branch || BRANCH_PATTERN.test(branch) || branch === repo.defaultBranch) {
    throw new Failure('run this on a task branch');
  }
  const target = `origin/${active.head.ref}`;
  // The task's own commits start after the newest point it shares with any
  // integration branch, including ones since squash-merged or rewritten.
  // A tip the task was cut from before later merges is not in its history, so
  // compare through the merge base with each tip, not ancestry.
  const candidates = [target, ...knownOldHeads(repo, active)]
    .filter((tip) => hasCommit(tip))
    .map((tip) => git(['merge-base', 'HEAD', tip], { allowFailure: true }).stdout.trim())
    .filter(Boolean)
    .map((sha) => ({ sha, depth: Number(git(['rev-list', '--count', sha])) }))
    .sort((a, b) => b.depth - a.depth);
  const upstream = candidates[0].sha;
  say(`rebasing ${branch} onto ${target}, starting after ${upstream.slice(0, 12)}`);
  const result = git(['rebase', '--onto', target, upstream], { allowFailure: true, stdio: 'inherit' });
  if (result.status !== 0) {
    throw new Failure(
      'the rebase stopped. Resolve each conflict so both sides survive, `git rebase --continue`, rerun the checks, then push.'
    );
  }
  say('rebased. Rerun the checks, push with the lease, and retarget the pull request if its base changed.');
  return 0;
}

function cmdSync() {
  const repo = repository();
  requireApplicable(repo);
  const active = requireActive(repo);
  const name = active.head.ref;
  // One retry, as for any lease push: a second rejection is reported.
  for (let attempt = 0; attempt < 2; attempt += 1) {
    fetch(repo);
    const base = `origin/${repo.defaultBranch}`;
    const old = git(['rev-parse', `origin/${name}`]);
    if (isAncestor(base, old)) {
      say(`${name} already contains ${repo.defaultBranch}`);
      return 0;
    }
    comment(active.number, `previous head ${old}`);
    const dir = mkdtempSync(path.join(tmpdir(), 'integration-sync-'));
    const worktree = path.join(dir, 'worktree');
    git(['worktree', 'add', '--quiet', '--detach', worktree, old]);
    const rebase = git(['-C', worktree, 'rebase', base], { allowFailure: true });
    if (rebase.status !== 0) {
      throw new Failure(
        `rebasing ${name} onto ${base} stopped on a conflict in ${worktree}. Resolve each conflict so both sides survive, ` +
          `\`git -C ${worktree} rebase --continue\`, rerun the checks there, then push with ` +
          `\`git -C ${worktree} push --force-with-lease=refs/heads/${name}:${old} origin HEAD:refs/heads/${name}\` ` +
          `and remove the worktree with \`git worktree remove ${worktree}\`.`
      );
    }
    const rebased = git(['-C', worktree, 'rev-parse', 'HEAD']);
    let pushed;
    try {
      pushed = pushIntegration(name, [`--force-with-lease=refs/heads/${name}:${old}`, `${rebased}:refs/heads/${name}`], old);
    } finally {
      git(['worktree', 'remove', worktree]);
      rmSync(dir, { recursive: true, force: true });
    }
    if (pushed) {
      say(`rebased ${name} onto ${base}. Task branches cut from it: run \`integration-branch rebase\`.`);
      describe(repo, active.number);
      return 0;
    }
    say(`${name} moved while it was being rebased; trying again`);
  }
  throw new Failure(`${name} moved twice while it was being rebased; stop and report`);
}

// --- note, summary, and describe -------------------------------------------------------

function cmdNote(args) {
  const text = args.join(' ').trim();
  if (!text) throw new Failure(USAGE, EXIT_USAGE);
  const repo = repository();
  requireApplicable(repo);
  const active = requireActive(repo);
  comment(active.number, `note: ${text.replace(/\s*\n\s*/g, ' ')}`);
  describe(repo, active.number);
  return 0;
}

function cmdSummary(args) {
  const [title, ...rest] = args.map((arg) => arg.replace(/\s*\n\s*/g, ' ').trim());
  const text = rest.join(' ').trim();
  if (!title || !text) throw new Failure(USAGE, EXIT_USAGE);
  const repo = repository();
  requireApplicable(repo);
  const active = requireActive(repo);
  comment(active.number, `summary: ${title}\n${text}`);
  describe(repo, active.number);
  return 0;
}

const NOTHING_TO_DO = /^(No additional action required\.?|None: merged by the agent\.?)$/i;

function handoffLine(body, label) {
  const line = (body || '').split('\n').find((entry) => entry.startsWith(`${label}:`));
  const text = line ? line.slice(label.length + 1).trim() : '';
  return text && !NOTHING_TO_DO.test(text) ? text : '';
}

/** The text under a `## <heading>` in a description, up to the next heading or closing line. */
function section(body, heading) {
  const lines = (body || '').split('\n');
  const start = lines.findIndex((line) => line.trim() === `## ${heading}`);
  if (start < 0) return '';
  const rest = lines.slice(start + 1);
  const end = rest.findIndex((line) => /^## /.test(line) || /^(Integration branch|Before merge|After merge):/.test(line));
  return (end < 0 ? rest : rest.slice(0, end)).join('\n').trim();
}

/** A task's short version as one line: its first paragraph, or '' when it has none. */
function shortVersion(pull) {
  const text = section(pull.body, 'The short version').split(/\n\s*\n/)[0];
  return text ? text.replace(/\s*\n\s*/g, ' ').trim() : '';
}

/** The newest summary an agent set with `summary`, as { title, text }. */
function latestSummary(lines) {
  const entry = lines.filter((line) => line.startsWith('summary: ')).pop();
  if (!entry) return null;
  const [title, ...text] = entry.slice('summary: '.length).split('\n');
  return { title: title.trim(), text: text.join(' ').trim() };
}

function fallbackTitle(merged) {
  if (!merged.length) return 'waiting for the first change';
  if (merged.length === 1) return merged[0].title;
  const more = merged.length - 1;
  return `${merged[0].title}, and ${more} more ${more === 1 ? 'change' : 'changes'}`;
}

function renderTitle({ merged, summary }) {
  return `${TITLE_PREFIX}${summary?.title || fallbackTitle(merged)}`;
}

const CHECK_WORDS = {
  none: 'none are set up for this repository on GitHub, so the checks each change records are the evidence',
  success: 'passed',
  passing: 'passed',
  pass: 'passed',
  failure: 'failed. Ask an agent to look into it before you merge',
  failing: 'failed. Ask an agent to look into it before you merge',
  fail: 'failed. Ask an agent to look into it before you merge',
  pending: 'still running. Wait for them to finish before you merge'
};

function renderBody({ name, repo, merged, notes, summary, checks }) {
  const count = `${merged.length} ${merged.length === 1 ? 'change' : 'changes'}`;
  const shortText = summary?.text || (merged.length ? '' : 'Nothing has been added to this bundle yet.');
  const lines = ['## The short version', ''];
  if (shortText) lines.push(shortText, '');
  lines.push(
    merged.length
      ? `This pull request bundles ${count} that agents finished and reviewed. ` +
          `Merging it puts all of them into \`${repo.defaultBranch}\` at once.`
      : `Agents add their finished, reviewed work here; you merge it into \`${repo.defaultBranch}\` when you are ready.`,
    ''
  );
  if (merged.length) {
    lines.push("## What's different now", '');
    for (const pull of merged) {
      const text = shortVersion(pull);
      lines.push(`- **${pull.title}** (#${pull.number})${text ? `: ${text}` : ''}`);
    }
    lines.push('');
  }
  const checkText = CHECK_WORDS[String(checks).toLowerCase()] || checks;
  lines.push(
    '## How we know it works',
    '',
    ...(merged.length ? ['- [ ] Each change was checked and reviewed before it joined this bundle; its own pull request says how.'] : []),
    `- [ ] Automatic checks on this bundle: ${checkText}.`,
    ''
  );
  if (notes.length) lines.push('## What to watch', '', ...notes.map((note) => `- ${note}`), '');
  const decisions = merged
    .map((pull) => [pull, section(pull.body, 'What needs your decision')])
    .filter(([, text]) => text);
  if (decisions.length) {
    lines.push('## What needs your decision', '');
    for (const [pull, text] of decisions) lines.push(`From #${pull.number}:`, '', text, '');
  }
  lines.push(
    `Integration branch: \`${name}\``,
    '',
    '<!-- `integration-branch describe` rewrites this description from the merged pull requests and this pull request\'s comments.',
    'Set the title and short version with `integration-branch summary`, and add notes with `integration-branch note`, not by editing it. -->',
    ''
  );
  const before = merged.map((pull) => [pull, handoffLine(pull.body, 'Before merge')]).filter(([, text]) => text);
  const after = merged.map((pull) => [pull, handoffLine(pull.body, 'After merge')]).filter(([, text]) => text);
  const format = (items) => items.map(([pull, text]) => `(#${pull.number}) ${text}`).join(' ');
  lines.push(`Before merge: ${before.length ? format(before) : 'No additional action required.'}`, '');
  lines.push(`After merge: ${after.length ? format(after) : 'No additional action required.'}`, '');
  return lines.join('\n');
}

function describe(repo, number) {
  const active = viewPull(number, true);
  const name = active.head.ref;
  const lines = toolComments(active);
  const numbers = new Set();
  for (const line of lines) {
    const merged = line.match(/^merged #(\d+)/)?.[1];
    if (merged) numbers.add(Number(merged));
  }
  // Pull requests merged without this tool still name themselves in the squash subject.
  const log = git(['log', '--format=%s', `origin/${repo.defaultBranch}..origin/${name}`], { allowFailure: true });
  for (const subject of log.stdout.split('\n')) {
    const merged = subject.match(/\(#(\d+)\)$/)?.[1];
    if (merged) numbers.add(Number(merged));
  }
  const merged = [...numbers]
    .sort((a, b) => a - b)
    .map((n) => viewPull(n))
    .filter((pull) => pull.merged && pull.base.ref === name);
  const notes = lines.filter((line) => line.startsWith('note: ')).map((line) => line.slice('note: '.length));
  const checks = ghAgent(['pr', 'checks', String(number)]).overall;
  const view = { name, repo, merged, notes, summary: latestSummary(lines), checks };
  withBodyFile(renderBody(view), (file) =>
    ghAgent(['pr', 'edit', String(number), '--title', renderTitle(view), '--body-file', file])
  );
}

function cmdDescribe() {
  const repo = repository();
  requireApplicable(repo);
  const active = requireActive(repo);
  fetch(repo);
  describe(repo, active.number);
  printActive(active);
  return 0;
}

// --- main ---------------------------------------------------------------------------

const commands = {
  find: cmdFind,
  ensure: cmdEnsure,
  merge: cmdMerge,
  rebase: cmdRebase,
  sync: cmdSync,
  note: cmdNote,
  summary: cmdSummary,
  describe: cmdDescribe
};

function main(argv) {
  const [name, ...args] = argv;
  if (!name || name === '-h' || name === '--help') {
    process.stdout.write(`${USAGE}\n`);
    return name ? 0 : EXIT_USAGE;
  }
  const command = commands[name];
  if (!command) {
    process.stderr.write(`${USAGE}\n`);
    return EXIT_USAGE;
  }
  try {
    return command(args);
  } catch (error) {
    if (!(error instanceof Failure)) throw error;
    say(error.message);
    return error.code;
  }
}

process.exitCode = main(process.argv.slice(2));
