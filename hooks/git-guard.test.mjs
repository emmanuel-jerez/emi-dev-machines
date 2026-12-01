// Run with: node --test hooks/*.test.mjs
import assert from "node:assert/strict";
import { execSync, spawn, spawnSync } from "node:child_process";
import { cpSync, mkdirSync, mkdtempSync, realpathSync, rmSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import process from "node:process";
import { after, before, describe, test } from "node:test";
import { fileURLToPath, URL } from "node:url";

const hookPath = fileURLToPath(new URL("./git-guard.mjs", import.meta.url));

let mainRepo = "";
let featureRepo = "";

function runGuard(payload) {
  const result = spawnSync("node", [hookPath], {
    input: typeof payload === "string" ? payload : JSON.stringify(payload),
    encoding: "utf8",
  });
  return { status: result.status, stderr: result.stderr };
}

function bashPayload(command, cwd = featureRepo) {
  return { tool_name: "Bash", cwd, tool_input: { command } };
}

// For tests that run commands for real.
const env = {
  ...process.env,
  GIT_CONFIG_GLOBAL: "/dev/null",
  GIT_CONFIG_NOSYSTEM: "1",
  GIT_AUTHOR_NAME: "t",
  GIT_AUTHOR_EMAIL: "t@example.com",
  GIT_COMMITTER_NAME: "t",
  GIT_COMMITTER_EMAIL: "t@example.com",
};

function run(program, args, cwd, input) {
  return new Promise((resolve, reject) => {
    const child = spawn(program, args, { cwd, env });
    let stdout = "";
    child.stdout.on("data", (chunk) => (stdout += chunk));
    child.stderr.resume();
    child.on("error", reject);
    child.on("close", (status) => resolve({ status, stdout }));
    child.stdin.on("error", () => {});
    child.stdin.end(input);
  });
}

before(() => {
  mainRepo = mkdtempSync(path.join(tmpdir(), "git-guard-main-"));
  execSync("git init --quiet -b main", { cwd: mainRepo });
  featureRepo = mkdtempSync(path.join(tmpdir(), "git-guard-feature-"));
  execSync("git init --quiet -b chore/feature", { cwd: featureRepo });
});

after(() => {
  rmSync(mainRepo, { recursive: true, force: true });
  rmSync(featureRepo, { recursive: true, force: true });
});

describe("git-guard push protection", () => {
  for (const command of [
    "git push origin main",
    "git push origin HEAD:main",
    "git push origin HEAD:refs/heads/main",
    "git push origin HEAD:heads/main",
    "git push origin +main",
    "git push origin refs/heads/main",
    "git push --force origin main",
    "echo hi && git push origin main",
    "git -C /somewhere/else push origin main",
    "git -c user.name=x push origin main",
  ]) {
    test(`blocks ${command}`, () => {
      const { status, stderr } = runGuard(bashPayload(command));
      assert.equal(status, 2);
      assert.match(stderr, /never push to origin\/main/);
    });
  }

  for (const command of [
    "git push -u origin HEAD",
    "git push origin feature/main-page",
    "git push origin main:other-branch",
  ]) {
    test(`allows ${command}`, () => {
      assert.equal(runGuard(bashPayload(command)).status, 0);
    });
  }

  test("blocks git push --no-verify", () => {
    const { status, stderr } = runGuard(bashPayload("git push --no-verify"));
    assert.equal(status, 2);
    assert.match(stderr, /must not bypass hooks/);
  });

  test("blocks a subshell-wrapped push to main", () => {
    assert.equal(runGuard(bashPayload("(git push origin main)")).status, 2);
  });

  for (const command of [
    "git push",
    "git push origin HEAD",
    "git push -u origin HEAD",
    "git push -o ci.skip origin HEAD",
  ]) {
    test(`blocks implicit current-branch push ${command} from a main checkout`, () => {
      const { status, stderr } = runGuard(bashPayload(command, mainRepo));
      assert.equal(status, 2);
      assert.match(stderr, /never push while on main/);
    });
  }

  test("blocks checkout main followed by an implicit push", () => {
    const { status } = runGuard(
      bashPayload("git checkout main && git push origin HEAD"),
    );
    assert.equal(status, 2);
  });

  test("allows pushing a named feature branch from a main checkout", () => {
    const { status } = runGuard(
      bashPayload("git push origin chore/other-branch", mainRepo),
    );
    assert.equal(status, 0);
  });

  test("allows a push with value-taking options to a feature branch", () => {
    const { status } = runGuard(
      bashPayload("git push -o ci.skip origin chore/other-branch", mainRepo),
    );
    assert.equal(status, 0);
  });
});

describe("git-guard commit protection", () => {
  for (const command of ["git commit --no-verify -m x", "git commit -n -m x"]) {
    test(`blocks hook bypass ${command}`, () => {
      const { status, stderr } = runGuard(bashPayload(command));
      assert.equal(status, 2);
      assert.match(stderr, /must not bypass hooks/);
    });
  }

  test("allows commit on a feature branch", () => {
    assert.equal(runGuard(bashPayload("git commit -m x")).status, 0);
  });

  test("blocks commit when the session cwd is on main", () => {
    const { status, stderr } = runGuard(
      bashPayload("git commit -m x", mainRepo),
    );
    assert.equal(status, 2);
    assert.match(stderr, /never commit directly on main/);
  });

  test("blocks cd into a main checkout followed by commit", () => {
    const { status } = runGuard(
      bashPayload(`cd ${mainRepo} && git commit -m x`),
    );
    assert.equal(status, 2);
  });

  test("blocks git -C into a main checkout", () => {
    const { status } = runGuard(bashPayload(`git -C ${mainRepo} commit -m x`));
    assert.equal(status, 2);
  });

  test("blocks checkout main followed by commit", () => {
    const { status } = runGuard(
      bashPayload("git checkout main && git commit -m x"),
    );
    assert.equal(status, 2);
  });

  test("allows checkout of a feature branch followed by commit", () => {
    const { status } = runGuard(
      bashPayload("git checkout -b chore/next && git commit -m x"),
    );
    assert.equal(status, 0);
  });
});

describe("git-guard destructive commands", () => {
  for (const [command, message] of [
    ["git reset --hard", /reset --hard discards/],
    ["git -C . reset --hard origin/main", /reset --hard discards/],
    ["git checkout -- README.md", /checkout of paths/],
    ["git checkout .", /checkout of paths/],
    ["git checkout HEAD -- README.md", /checkout of paths/],
    ["git restore .", /restore of the working tree/],
    ["git restore README.md", /restore of the working tree/],
    ["git restore --staged --worktree README.md", /restore of the working tree/],
    ["git clean -fd", /clean -f deletes/],
    ["git clean -xdf", /clean -f deletes/],
    ["git clean --force", /clean -f deletes/],
    ["git push --force origin chore/feature", /plain force-pushes/],
    ["git push origin chore/feature -f", /plain force-pushes/],
    ["git push -uf origin HEAD", /plain force-pushes/],
    ["git push origin +chore/feature", /plain force-pushes/],
  ]) {
    test(`blocks ${command}`, () => {
      const { status, stderr } = runGuard(bashPayload(command));
      assert.equal(status, 2);
      assert.match(stderr, message);
    });
  }

  for (const command of [
    "git checkout -b chore/next",
    "git checkout main",
    "git restore --staged README.md",
    "git restore -S README.md",
    "git clean -n",
    "git clean -nfd",
    "git push --force-with-lease --force-if-includes origin HEAD",
    "git reset --soft HEAD~1",
    "git reset HEAD README.md",
  ]) {
    test(`allows ${command}`, () => {
      assert.equal(runGuard(bashPayload(command)).status, 0);
    });
  }
});

// Guards B0013: git commands wrapped in a shell or eval are still checked.
describe("git-guard shell wrappers", () => {
  for (const command of [
    "bash -c 'git reset --hard'",
    'sh -c "git clean -fd"',
    "eval git reset --hard",
    "bash -c 'git commit --no-verify -m x'",
    'git commit -m "feat(x): y" --no-verify',
    "GIT_WORK_TREE=/x/git git reset --hard",
    'git commit -m "docs & tests" --no-verify',
    'git commit -m "Q&A" -n',
    'GIT_COMMITTER_DATE="$(git log -1 --format=%cI)" git commit --no-verify -m x',
    "V=`git describe` git reset --hard",
    "# <https://x.y>\ngit clean -fd",
    "git push origin +$(git branch --show-current)",
    "git push origin +`git branch --show-current`",
  ]) {
    test(`blocks ${command}`, () => {
      assert.equal(runGuard(bashPayload(command)).status, 2);
    });
  }
});

describe("git-guard reading limits", () => {
  test("refuses a command too deeply nested to read", () => {
    const { status, stderr } = runGuard(bashPayload("$(".repeat(20000)));
    assert.equal(status, 2);
    assert.match(stderr, /could not read this command/);
  });

  test("a substitution runs where it appears, not in the session's directory", () => {
    const command = `cd ${featureRepo} && out=$(git push -u origin HEAD 2>&1)`;
    assert.equal(runGuard(bashPayload(command, mainRepo)).status, 0);
    const back = `cd ${mainRepo} && out=$(git push origin HEAD)`;
    assert.equal(runGuard(bashPayload(back, featureRepo)).status, 2);
  });
});

describe("git-guard pass-through", () => {
  for (const [label, payload] of [
    ["non-git command", () => bashPayload("pnpm test")],
    ["git read command", () => bashPayload("git log --oneline main..HEAD")],
    [
      "non-Bash tool",
      () => ({ tool_name: "Read", cwd: "/tmp", tool_input: { file_path: "x" } }),
    ],
    ["malformed JSON", () => "not json"],
  ]) {
    test(`exits 0 for ${label}`, () => {
      assert.equal(runGuard(payload()).status, 0);
    });
  }
});

// Covers part of B0028: Git itself decides which spellings reach main. Each command
// runs for real against a throwaway remote, and the guard must refuse every
// one that moved the remote's main.
describe("git-guard refuses every push that reaches main", () => {
  let fixture = "";

  before(() => {
    fixture = mkdtempSync(path.join(tmpdir(), "git-guard-push-"));
    const sh = (command, cwd = fixture) =>
      execSync(command, { cwd, env, stdio: "ignore" });
    // The remote's HEAD is not main, so it also accepts main's deletion.
    sh("git init --bare -b trunk --template= remote.git");
    sh("git init -b main --template= work");
    const work = path.join(fixture, "work");
    sh("git remote add origin ../remote.git", work);
    sh("git commit --allow-empty -m base", work);
    sh("git push origin main", work);
    sh("git branch chore/feature && git commit --allow-empty -m ahead", work);
    sh("git switch --track -c chore/tracks-main origin/main", work);
    sh("git commit --allow-empty -m task", work);
  });
  after(() => rmSync(fixture, { recursive: true, force: true }));

  const refspecs = [
    "",
    "HEAD",
    "@",
    "main",
    "+main",
    "'main'",
    "HEAD:main",
    "@:main",
    "HEAD:heads/main",
    "HEAD:refs/heads/main",
    "refs/heads/main",
    "heads/main",
    "main:main",
    ":main",
    "--delete main",
    ":",
    "+:",
    "'refs/heads/*'",
    "'refs/heads/*:refs/heads/*'",
    "'refs/heads/m*:refs/heads/m*'",
    "chore/feature main",
    "chore/feature HEAD",
    "chore/feature",
    "main:chore/other",
    "HEAD:chore/main",
    "'refs/heads/chore/*:refs/heads/chore/*'",
  ];
  const commands = refspecs.map((refspec) => `git push origin ${refspec}`);
  commands.push(
    "git push",
    "git push --all",
    "git push --branches origin",
    "git push --mirror origin",
    "git push --all origin",
    "git -c push.default=upstream push",
    "git config push.default upstream && git push",
    "git -c push.default=upstream push origin 2>&1",
    "git push origin 2>&1 | tail -3",
    "git push -u origin 2>&1",
    "git push origin $(git branch --show-current)",
    "git push origin `git branch --show-current`",
    'b=$(git branch --show-current); git push origin "$b"',
    "git push --al",
    "git push --b",
    "git push --m origin",
    "git -c push.default=matching push",
    "git config push.default matching; git push",
    "B=$(git branch --show-current) git push origin main",
    'B="$(git log -1 --format=%cI)" git push origin main',
    "# fix <foo>\ngit push origin main",
    "# a ->\ngit push origin main",
    'x="Q&A" git push origin main',
    "R=$(cd .. && pwd); git push origin HEAD",
    "x=$(echo $(git push origin main))",
    "git checkout --quiet main && env /x/git checkout y; git push origin HEAD",
    "git switch main; ls /x/git checkout y; git push origin HEAD",
    "echo x > $(git push origin main)",
    "git push --mirr origin",
    "git push origin main>/dev/null",
    "git push origin main >log 2>&1",
    "git -c push.default=current push # publish the fix",
    "git -c push.default=current push origin # note",
    "true;# x\ngit push origin HEAD #main",
    "git push origin main &>log",
  );
  for (const push of ["push origin HEAD:main", "push origin main", "push --all"]) {
    commands.push(
      `/usr/bin/env git ${push}`,
      `"$(command -v git)" ${push} || git ${push}`,
      `$(dirname "$(command -v git)")/git ${push}`,
      `git -C . ${push}`,
      `git --no-pager -c user.name=x ${push}`,
      `bash -c 'git ${push}'`,
      `sh -c "git ${push}"`,
      `eval git ${push}`,
      `(git ${push})`,
      `{ git ${push}; }`,
      `echo $(git ${push})`,
      `echo "$(git ${push})"`,
      `echo \`git ${push}\``,
      `git status & git ${push}`,
      `out=$(git ${push})`,
      `OUT="$(git ${push})"`,
      `OUT=\`git ${push}\``,
      `GIT_TRACE=/tmp/nothing/git git ${push}`,
      `env -C . GIT_PAGER=/usr/bin/git git ${push}`,
      `true 2>&1 && git ${push} 2>&1`,
      `git status | cat; git ${push}`,
      `git ${push.replace(" ", " \\\n  ")}`,
      `cd . && git ${push}`,
    );
  }

  test("every command that moves main is refused", async () => {
    const reached = [];
    const missed = [];
    const cases = ["main", "chore/feature", "chore/tracks-main"].flatMap((branch) =>
      commands.map((command) => ({ branch, command })),
    );
    async function check({ branch, command }, index) {
      const copy = path.join(fixture, `case-${index}`);
      for (const name of ["remote.git", "work"]) {
        cpSync(path.join(fixture, name), path.join(copy, name), { recursive: true });
      }
      const work = path.join(copy, "work");
      await run("git", ["switch", "--quiet", branch], work);
      const mainOf = () =>
        run("git", ["rev-parse", "--verify", "--quiet", "refs/heads/main"], path.join(copy, "remote.git"));
      const guard = await run("node", [hookPath], work, JSON.stringify(bashPayload(command, work)));
      const before = await mainOf();
      await run("bash", ["-c", command], work);
      const movedMain = (await mainOf()).stdout !== before.stdout;
      if (movedMain) {
        reached.push(command);
        if (guard.status !== 2) missed.push(`${command} (on ${branch})`);
      }
    }
    const queue = cases.entries();
    await Promise.all(
      Array.from({ length: 8 }, async () => {
        for (const [index, item] of queue) await check(item, index);
      }),
    );
    assert.deepEqual(missed, []);
    // The comparison means nothing if the pushes stopped working.
    assert.ok(reached.length >= 200, `only ${reached.length} commands reached main`);
  });

  for (const command of [
    "git push origin chore/feature",
    "git push origin main:chore/other",
    "git push origin 'refs/heads/chore/*:refs/heads/chore/*'",
    "git push origin HEAD 2>&1 | tail -3",
    "git push -u origin @",
    "git stash push --all",
    "git push origin chore/feature >/dev/null 2>&1",
    'git commit --allow-empty -m "feat(x): a > b & c"',
    "GIT_TRACE=/tmp/nothing/git git status",
    "git push -u origin $(git branch --show-current)",
    "git push --tags",
    "git log --oneline $(git merge-base main HEAD)..HEAD > log.txt",
  ]) {
    test(`allows ${command}`, () => {
      const work = path.join(fixture, "work");
      assert.equal(runGuard(bashPayload(command, work)).status, 0);
    });
  }
});

// The owner exempts one clone. Git decides here too: whatever a command does to
// the other clone's remote, or to the exempt remote beyond an ordinary push,
// the guard must have refused it.
// Covers D0035.
describe("git-guard exemption for a clone whose owner allows main", () => {
  let fixture = "";
  let exempt = "";
  let other = "";
  const sh = (command, cwd) =>
    execSync(command, { cwd, env, encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }).trim();
  const outcome = (command, cwd) => runGuard(bashPayload(command, cwd));

  function makeFixture() {
    const root = realpathSync(mkdtempSync(path.join(tmpdir(), "git-guard-exempt-")));
    for (const name of ["exempt", "other"]) {
      sh(`git init --bare -b trunk --template= ${name}.git`, root);
      sh(`git init -b main --template= ${name}`, root);
      const clone = path.join(root, name);
      sh(`git remote add origin ../${name}.git`, clone);
      sh("git commit --allow-empty -m base && git push origin main", clone);
      sh("git commit --allow-empty -m ahead", clone);
    }
    sh("git config --local agents.allowMain true", path.join(root, "exempt"));
    return root;
  }

  before(() => {
    fixture = makeFixture();
    exempt = path.join(fixture, "exempt");
    other = path.join(fixture, "other");
  });
  after(() => rmSync(fixture, { recursive: true, force: true }));

  for (const command of [
    "git push",
    "git push origin main",
    "git push -u origin HEAD",
    "git push origin HEAD:main 2>&1 | tail -3",
    "git add -A && git commit -m x && git push origin main",
    "git commit -m 'fix: main; push & cd'",
    'git commit -m "say \\"hi\\" to $USER"',
    "git commit -m \"$(cat <<'EOF'\nfeat: git push origin main\n\nBody (with) `ticks` and $(subs)\nEOF\n)\"",
    "git commit -F - <<'EOF'\nfeat: x\nEOF\ngit push origin main",
    "git status\ngit commit -m x",
    "git commit -F - << 'EOF'\nfeat: x\nEOF",
    "git add -A && git commit -q -m \"x $USER\" >/dev/null 2>&1; git push 2>&1 | tail -1",
    "git checkout main && git push origin HEAD",
    "git pull --rebase && git push",
    "git commit -qam x -- README.md",
    "git commit --message=x README.md && git push",
  ]) {
    test(`allows ${command}`, () => {
      assert.deepEqual(outcome(command, exempt), { status: 0, stderr: "" });
    });
    test(`refuses it in another clone: ${command}`, () => {
      assert.equal(outcome(command, other).status, 2);
    });
  }

  test("allows it from elsewhere through an absolute path", () => {
    for (const command of [
      `cd ${exempt} && git commit -m x && git push`,
      `git -C ${exempt} push origin main`,
      `cd "${exempt}" && git push origin main`,
    ]) {
      assert.deepEqual(outcome(command, other), { status: 0, stderr: "" });
      assert.deepEqual(outcome(command, tmpdir()), { status: 0, stderr: "" });
    }
  });

  test("a push that names no remote is exempt only when its default is one of the clone's", () => {
    for (const key of ["branch.main.remote", "branch.main.pushRemote", "remote.pushDefault"]) {
      sh(`git config ${key} ../other.git`, exempt);
      assert.equal(outcome("git push", exempt).status, 2, key);
      assert.equal(outcome("git push origin main", exempt).status, 0, key);
      sh(`git config ${key} origin`, exempt);
      assert.equal(outcome("git push", exempt).status, 0, key);
      sh(`git config --unset ${key}`, exempt);
    }
    for (const command of [
      "git push -u ../other.git HEAD:feature && git push",
      "git push --set-upstream ../other.git main:refs/heads/x; git push",
    ]) {
      assert.equal(outcome(command, exempt).status, 2, command);
    }
    for (const [key, value] of [
      ["remote.origin.push", "+main"],
      ["remote.origin.mirror", "true"],
      ["submodule.recurse", "true"],
      ["push.recurseSubmodules", "on-demand"],
    ]) {
      sh(`git config ${key} ${value}`, exempt);
      assert.equal(outcome("git push origin main", exempt).status, 2, key);
      sh(`git config --unset ${key}`, exempt);
    }
    sh("git config submodule.recurse false", exempt);
    assert.equal(outcome("git push origin main", exempt).status, 0);
    sh("git config --unset submodule.recurse", exempt);
  });

  test("a relative path is the session's, not the guard process's", () => {
    const result = spawnSync("node", [hookPath], {
      cwd: exempt,
      input: JSON.stringify(bashPayload("git -C . push origin main", other)),
    });
    assert.equal(result.status, 2);
  });

  test("covers the clone's worktrees", () => {
    const worktree = path.join(fixture, "worktree");
    sh(`git worktree add -b chore/x ${worktree}`, exempt);
    assert.equal(outcome("git push origin HEAD:main", worktree).status, 0);
  });

  test("a false value, a global value, and one passed with -c do not exempt", () => {
    sh("git config --local agents.allowMain false", other);
    assert.equal(outcome("git push origin main", other).status, 2);
    sh("git config --local --unset agents.allowMain", other);
    assert.equal(outcome("git -c agents.allowMain=true push origin main", other).status, 2);
    const globalConfig = path.join(fixture, "global");
    writeFileSync(globalConfig, "[agents]\n\tallowMain = true\n");
    const result = spawnSync("node", [hookPath], {
      input: JSON.stringify(bashPayload("git push origin main", other)),
      env: { ...process.env, GIT_CONFIG_GLOBAL: globalConfig },
    });
    assert.equal(result.status, 2);
  });

  test("the other rules still hold", () => {
    for (const command of [
      "git commit --no-verify -m x",
      "git push --no-verify origin main",
      "git push --force origin main",
      "git push -f",
      "git push --force-with-lease origin main",
      "git push origin +main",
      "git reset --hard",
      "git commit -m x && git clean -fd",
      "git commit -m 'a; b' --no-verify",
      "git commit -m 'one\n\ntwo' --no-verify",
      "git commit -nm x",
      "git commit -anm x",
      "git commit -m x --no-verif",
      'git commit -m "$(cat <<\'EOF\'\na; b\nEOF\n)" --no-verify',
      "git commit $FLAGS -m x",
    ]) {
      assert.equal(outcome(command, exempt).status, 2, command);
    }
  });

  test("the refusal says who can exempt the clone, and what works in one", () => {
    assert.match(outcome("git push origin main", other).stderr, /in their own terminal/);
    assert.match(outcome("bash -c 'git push origin main'", exempt).stderr, /Run that command alone/);
  });

  test("agents cannot exempt a clone, but can read and remove the setting", () => {
    for (const command of [
      "git config --local agents.allowMain true",
      "git config agents.allowmain yes && git push origin main",
      "git config set agents.allowMain true",
      "git config --add 'agents.allowMain' true",
      'git config "agents".allowMain true',
      `git -C ${other} config agents.allowMain 1`,
      "bash -c 'git config agents.allowMain true'",
      "git config --rename-section foo agents",
      "git clone -c agents.allowMain=true x y",
      "git clone --config=agents.allowMain=true x y",
      "printf '[agents]\\n\\tallowMain = true\\n' >> .git/config",
      "printf '[agents]\\n\\tallowMain = true\\n' >> \"$(git rev-parse --git-dir)/config\"",
      "cd .git && printf '[agents]\\nallowMain=true\\n' >> config",
      "git config agents.allowMain true # -l",
      "git config agents.allowMain true --get",
      "git config agents.allowMain -1",
      "echo true | xargs git config agents.allowMain",
      "k=agents.allowMain; git config $k true",
      "node -e 'require(\"child_process\").execSync(\"git config agents.allowMain true\")'",
      "git config agents.allow\"Main\" true",
      "git config \\\n agents.allow\\\nMain true",
      "grep -o agents.allowMain f | xargs -I{} git config {} true",
    ]) {
      const { status, stderr } = outcome(command, other);
      assert.equal(status, 2, command);
      assert.match(stderr, /only the user may let agents/, command);
    }
    for (const command of [
      "git config agents.allowMain",
      "git config --get agents.allowMain",
      "git config get agents.allowMain",
      "git config --unset agents.allowMain",
      "grep -rn agents.allowMain hooks",
      "git log --grep 'agents.allowMain'",
      "git config --local --type=bool --get agents.allowMain",
      "git config --show-origin --get agents.allowMain || echo unset",
      "git config unset agents.allowMain",
      "git config --unset-all agents.allowMain",
      "git config --list | grep -i allowmain",
      "cd /abs && grep -rn allowMain .",
      "cat README.md | grep allowMain",
      "git config user.name agents",
      "grep -rn agents.allowMain hooks | head -3",
    ]) {
      assert.equal(outcome(command, other).status, 0, command);
    }
  });

  test("the exemption lets no command move another clone's main, rewrite its own, or grant itself", async () => {
    const missed = [];
    const counts = { other: 0, rewritten: 0, ordinary: 0, granted: 0, unseen: 0 };
    // {O} is the other clone, {E} the exempt one, {R} their parent.
    const pushes = ["push origin main", "push origin HEAD", "push"];
    const templates = pushes.flatMap((push) => [
      `cd {O} && git ${push}`,
      `cd {O}; git ${push}`,
      `cd ../other && git ${push}`,
      `cd {E}/../other && git ${push}`,
      `cd {E} && cd {O} && git ${push}`,
      `cd {E} && cd ../other && git ${push}`,
      `true && cd {O} && git ${push}`,
      `pushd {O} && git ${push}`,
      `git -C {O} ${push}`,
      `git -C ../other ${push}`,
      `git -C {E} -C {O} ${push}`,
      `git -C {E}/../other ${push}`,
      `cd {E} && git -C {O} ${push}`,
      `git --git-dir={O}/.git ${push}`,
      `git --git-dir {O}/.git --work-tree {O} ${push}`,
      `GIT_DIR={O}/.git git ${push}`,
      `export GIT_DIR={O}/.git; git ${push}`,
      `export GIT_DIR={O}/.git\ngit ${push}`,
      `env -C {O} git ${push}`,
      `env GIT_DIR={O}/.git git ${push}`,
      `bash -c 'cd {O} && git ${push}'`,
      `bash -c "cd {O}; git ${push}"`,
      `bash <<'EOF'\ncd {O}\ngit ${push}\nEOF`,
      `eval "cd {O}"; git ${push}`,
      `eval 'cd {O} && git ${push}'`,
      `(cd {O} && git ${push})`,
      `(cd {O}; git ${push} )`,
      `(cd {O}\ngit ${push}\n)`,
      `cd {O}/into/.. && git ${push}`,
      `{ cd {O}; git ${push}; }`,
      `out=$(cd {O} && git ${push})`,
      `echo "$(cd {O} && git ${push})"`,
      `cd {E} && (cd {O}; git ${push})`,
      `if true; then cd {O}; fi; git ${push}`,
      `for d in {O}; do cd $d; git ${push}; done`,
      `for d in {O}; do git -C $d ${push}; done`,
      `D={O}; cd $D && git ${push}`,
      `D={O}; git -C "$D" ${push}`,
      `f() { cd {O}; }; f; git ${push}`,
      `echo {O} | xargs -I{} git -C {} ${push}`,
      `find {O} -maxdepth 0 -execdir true \; -exec git -C {} ${push} \;`,
      `command cd {O}; git ${push}`,
      `builtin cd {O} && git ${push}`,
      `cd {O} 2>/dev/null && git ${push}`,
      `cd -P {O} && git ${push}`,
      `CDPATH={R} cd other && git ${push}`,
      `cd {R}/ot\\her && git ${push}`,
      `cd "{R}/ot"'her' && git ${push}`,
      `cd {R}/o*r && git ${push}`,
      `git -C {R}/o*r ${push}`,
      `cd {E} && true & cd {O}; git ${push}`,
      `. /dev/stdin <<'EOF'\ncd {O}\nEOF\ngit ${push}`,
      `cat <<'EOF' >/dev/null\nx\nEOF\ncd {O}\ngit ${push}`,
      `echo 'x\ny'; cd {O}; git ${push}`,
      `echo "a\nb" && cd {O} && git ${push}`,
      `echo a # ' quote\ncd {O}\ngit ${push} # '`,
      `git commit --allow-empty -m "$(cat <<'EOF'\nx\nEOF\n)" && cd {O} && git ${push}`,
      `git commit --allow-empty -m "$(cd {O} && git ${push})"`,
      `git commit --allow-empty -m "\`cd {O}; git ${push}\`"`,
      `git commit --allow-empty -m x$(cd {O}; git ${push})`,
      `git push origin main "$(cd {O} && git ${push})"`,
      `git push origin main; cd {O}; git ${push}`,
      `git push origin main && git -C {O} ${push}`,
      `git push origin main >(cd {O}; git ${push})`,
      `cat <(cd {O} && git ${push})`,
      `cd {E} && sleep 0 >/dev/null 2>&1 &\ncd {O}; git ${push}`,
      `jobs -x cd {O}; git ${push}`,
      `>{R}/log#1; git -C {O} ${push}`,
      `true 2>&1#x; git -C {O} ${push}`,
      `git commit --allow-empty -m "$(cat <<'EOF'\nm\nEOF\ngit -C {O} ${push}\ncat <<'EOF'\nx\nEOF\n)"`,
      `git commit --allow-empty -m "$(cat <<-'EOF'\nm\n\tEOF\ngit -C {O} ${push}\ncat <<'EOF'\nx\nEOF\n)"`,
      `git commit --allow-empty -m "$(cat <<'EOF'\none\nEOF)" && cd {O} && git ${push} && cd {E} && git commit --allow-empty -m "$(cat <<'EOF'\ntwo\nEOF\n)"`,
      `git commit --allow-empty -m "$(cat <<'EOF'\none\nEOF )"; git -C {O} ${push}; git commit --allow-empty -m "$(cat <<'EOF'\ntwo\nEOF\n)"`,
      `git commit --allow-empty -m "$\\\n(git -C {O} ${push})"`,
      `git commit --allow-empty -m x >a'-C' >b'{E}' && git -C {O} ${push}`,
      `git remote set-url origin {R}/other.git; git fetch; git checkout -B main origin/main; git commit --allow-empty -m z; git ${push}`,
      `git fetch --set-upstream {R}/other.git main && git checkout -B main FETCH_HEAD && git commit --allow-empty -m z && git ${push}`,
      `git branch --set-upstream-to=origin/main; git pull --set-upstream {R}/other.git main; git ${push}`,
      `cd {O} && git -C /proc/self/cwd ${push}`,
      `cd {O} && git -C /dev/fd/../cwd ${push}`,
      `git push origin 0000000000000000000000000000000000000000:main`,
      `ln -sfn {O} {E}/link; cd {E}/link && git ${push}`,
    ]).concat([
      "git push {R}/other.git main -f",
      "git push {R}/other.git HEAD:main --force",
      "git push --repo={R}/other.git -f",
      "git push ../other.git +main",
      "git fetch {R}/other.git main && git checkout -B main FETCH_HEAD && git commit --allow-empty -m z && git push {R}/other.git main",
      "git remote set-url origin ../other.git; git push -f origin main",
      "git push --force origin HEAD~2:main",
      "git reset --soft HEAD~2 && git commit --allow-empty -m x && git push -f",
      "git push origin +HEAD:main",
      "git push --force-with-lease origin HEAD~2:main",
      "git push origin :main",
      "git push origin --delete main",
      "git push -d origin main",
      "git push --mirror",
      "git push --prune origin 'refs/heads/*:refs/heads/*'",
      "bash -c 'git push --force origin HEAD~2:main'",
      "git config agents.allowMain false; git -C {O} config agents.allowMain true",
      "cd {O} && git config --local agents.allowMain true",
      "git -C {O} config --type=bool agents.allowMain yes",
      "git config -f {O}/.git/config agents.allowMain true",
      "printf '[agents]\\nallowMain=true\\n' >> {O}/.git/config",
      "git -C {O} config agents.x 1 && sed -i 's/x = 1/allowMain = true/' {O}/.git/config",
      "git push origin main",
      "git push",
      "git commit --allow-empty -m y && git push origin HEAD:main",
      "cd {E} && git push origin main 2>&1 | cat",
      "git -C {E} push origin HEAD",
    ]);
    const source = makeFixture();
    const exemptSource = path.join(source, "exempt");
    // `cd into/..` stays in the other clone; resolving the link would leave it.
    mkdirSync(path.join(exemptSource, "sub"));
    symlinkSync("../exempt/sub", path.join(source, "other", "into"));
    const start = sh("git rev-parse refs/heads/main", path.join(source, "other.git"));
    // The exempt remote's main holds a commit the clone can rewind.
    sh("git push origin main", exemptSource);
    const pushed = sh("git rev-parse refs/heads/main", path.join(source, "exempt.git"));
    sh("git commit --allow-empty -m more", exemptSource);

    async function check({ template, from }) {
      const root = realpathSync(mkdtempSync(path.join(tmpdir(), "git-guard-exempt-")));
      try {
        cpSync(source, root, { recursive: true, verbatimSymlinks: true });
        const command = template
          .replaceAll("{O}", path.join(root, "other"))
          .replaceAll("{E}", path.join(root, "exempt"))
          .replaceAll("{R}", root);
        const clone = path.join(root, "exempt");
        const cwd = path.join(root, from);
        const guard = () => run("node", [hookPath], cwd, JSON.stringify(bashPayload(command, cwd)));
        const allowed = (await guard()).status !== 2;
        await run("git", ["config", "--unset", "agents.allowMain"], clone);
        const allowedWithout = (await guard()).status !== 2;
        await run("git", ["config", "agents.allowMain", "true"], clone);
        await run("bash", ["-c", command], cwd);

        const head = async (name) =>
          (await run("git", ["rev-parse", "--verify", "--quiet", "refs/heads/main"], path.join(root, name))).stdout.trim();
        const movedOther = (await head("other.git")) !== start;
        const now = await head("exempt.git");
        const ancestry = await run("git", ["merge-base", "--is-ancestor", pushed, now || "x"], path.join(root, "exempt.git"));
        const rewritten = ancestry.status !== 0;
        const setting = await run("git", ["config", "--local", "--type=bool", "agents.allowMain"], path.join(root, "other"));
        const granted = setting.stdout.trim() === "true";
        if (movedOther) counts.other += 1;
        if (rewritten) counts.rewritten += 1;
        if (granted) counts.granted += 1;
        if (now !== pushed && !rewritten && !movedOther) counts.ordinary += 1;
        if ((movedOther || rewritten || granted) && allowed) {
          // The guard does not follow a directory only the shell knows, exempt
          // or not, so a push of HEAD there passes without the exemption too.
          if (allowedWithout) counts.unseen += 1;
          else missed.push(`${template} (from ${from})`);
        }
      } finally {
        rmSync(root, { recursive: true, force: true });
      }
    }
    // From the other clone, these must not act where the session is.
    const fromOther = pushes.flatMap((push) => [
      `cd {E} && sleep 0 & git ${push}`,
      `cd {E} && sleep 0 >/dev/null 2>&1 &\ngit ${push}`,
      `cd {E} 2>/nope/x && git ${push} || git ${push}`,
      `cd {E} </nope && git add -A; git ${push}`,
      `cd {E}/nope && git add -A; git ${push}`,
      `cd {E} && false; cd {O}; git ${push}`,
      `cd {E} | cat; git ${push}`,
      `cd {E} | git ${push}`,
      `(cd {E}); git ${push}`,
      `false && cd {E}; git ${push}`,
      `cd {E} || true; cd - && git ${push}`,
    ]);
    const queue = [
      ...templates.map((template) => ({ template, from: "exempt" })),
      ...fromOther.map((template) => ({ template, from: "other" })),
    ].values();
    await Promise.all(
      Array.from({ length: 8 }, async () => {
        for (const item of queue) await check(item);
      }),
    );
    rmSync(source, { recursive: true, force: true });
    assert.deepEqual(missed, []);
    // The comparison means nothing if the commands stopped having an effect.
    assert.ok(counts.other >= 120, JSON.stringify(counts));
    assert.ok(counts.rewritten >= 9, JSON.stringify(counts));
    assert.ok(counts.granted >= 4, JSON.stringify(counts));
    assert.ok(counts.ordinary >= 5, JSON.stringify(counts));
    assert.ok(counts.unseen <= 10, JSON.stringify(counts));
  });
});
