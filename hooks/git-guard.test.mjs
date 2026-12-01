// Run with: node --test hooks/*.test.mjs
import assert from "node:assert/strict";
import { execSync, spawn, spawnSync } from "node:child_process";
import { cpSync, mkdtempSync, rmSync } from "node:fs";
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
