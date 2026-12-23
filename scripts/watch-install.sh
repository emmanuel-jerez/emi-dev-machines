#!/usr/bin/env bash
# Exercise only committed files. Never mount the caller's checkout or home.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
image=ubuntu:24.04@sha256:168a88cc61bdd95c8f871e3903d4e0a525e340c2b28a70dadd6d1503ecc7c391
bws="$HOME/projects/bws-agent"
tip="$(git rev-parse HEAD)"
bws_tip="$(git -C "$bws" rev-parse HEAD)"
printf 'Watching %s with bws-agent %s\n' "$tip" "$bws_tip" || true

# An empty Docker config prevents automatic injection of the host's proxy credentials.
config="$(mktemp -d)"
unset DOCKER_CONTEXT DOCKER_TLS DOCKER_TLS_VERIFY DOCKER_CERT_PATH
export DOCKER_CONFIG="$config" DOCKER_HOST=unix:///var/run/docker.sock
container=
cleanup() {
  if [[ -n "${container:-}" ]]; then docker rm -f "$container" >/dev/null; fi
  rmdir "$config"
}
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
container="$(docker run -d --rm "$image" sleep 1h)"
docker exec "$container" bash -ec '
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq sudo git
  echo "ubuntu ALL=(ALL) NOPASSWD: ALL" >/etc/sudoers.d/ubuntu
  mkdir /home/ubuntu/projects
'
git archive --prefix=emi-dev-machines/ "$tip" | docker cp - "$container:/home/ubuntu/projects/"
git -C "$bws" archive --prefix=bws-agent/ "$bws_tip" | docker cp - "$container:/home/ubuntu/projects/"
docker exec "$container" chown -R ubuntu:ubuntu /home/ubuntu/projects

docker exec -i -e USER=ubuntu -u ubuntu -w /home/ubuntu "$container" bash -se <<'WATCH'
set -uo pipefail
repo="$HOME/projects/emi-dev-machines"
install_and_check() {
  printf '\n== %s ==\n' "$1" || true
  # A returning user's profile loads the Node installed on the first run.
  bash -lc '"$HOME/projects/emi-dev-machines/scripts/install.sh"' </dev/null
  bash -lic 'set -e
    node --version
    pnpm --version
    command -v codex
    claude --version
    command -v agent-records
    command -v bws-secret-run
    type -t git-sync'
  for seed in "$repo"/agents/config/*.md; do
    cmp "$seed" ".agents/${seed##*/}"
  done
  test -L .codex/AGENTS.md
  test .codex/AGENTS.md -ef .agents/AGENTS.md
  cmp "$repo/claude/config/CLAUDE.md" .claude/CLAUDE.md
  for client in .claude .codex; do
    diff -r "$repo/skills/records" "$client/skills/records"
  done
}

# Compare managed state by content, modes and link targets, ignoring cache churn.
snapshot() {
  local paths=(
    .agents .codex .claude .config/emi-dev-machines .config/pnpm .local/bin
    .local/share/{claude,fnm,pnpm/bin,uv/python} .bashrc .profile .gitconfig
    /etc/apt/apt.conf.d/{20auto-upgrades,52emi-dev-machines-security-upgrades}
    /usr/local/bin /usr/local/go
  )
  find "${paths[@]}" -printf '%m %p %l\n' | sort
  find "${paths[@]}" -type f -exec sha256sum {} + | sort
  find . -name '*.backup-*' | sort
}

assert_codex_default_config() {
  if awk '/^[[:space:]]*\[/ { exit } /^[[:space:]]*model_verbosity[[:space:]]*=/ { found = 1; exit } END { exit !found }' .codex/config.toml; then
    printf 'expected top-level model_verbosity to be absent from .codex/config.toml\n' >&2
    exit 1
  fi
  if ! awk '
    /^[[:space:]]*\[/ { in_features = ($0 ~ /^[[:space:]]*\[[[:space:]]*features[[:space:]]*\][[:space:]]*(#.*)?$/) }
    in_features && $0 == "memories = false" { seen_memories = 1 }
    in_features && $0 == "omit_skill_descriptions = false" { seen_omit = 1 }
    END { exit !(seen_memories && seen_omit) }
  ' .codex/config.toml; then
    printf 'expected [features] memories = false and omit_skill_descriptions = false in .codex/config.toml\n' >&2
    exit 1
  fi
}

assert_codex_find_docs_prompt() {
  local expected_desc
  expected_desc="$(python3 - "$1" <<'PY'
import re, sys

text = open(sys.argv[1], encoding="utf-8").read()
m = re.match(r"^---\n(.*?)\n---\n", text, re.S)
assert m, "missing frontmatter"
lines = m.group(1).splitlines()
for i, line in enumerate(lines):
    if line == "description: >-":
        block = []
        for nxt in lines[i + 1:]:
            if nxt == "":
                block.append("")
            elif nxt.startswith("  "):
                block.append(nxt[2:])
            else:
                break
        paras, cur = [], []
        for b in block:
            if b == "":
                if cur:
                    paras.append(" ".join(cur))
                    cur = []
            else:
                cur.append(b)
        if cur:
            paras.append(" ".join(cur))
        print("\n".join(paras), end="")
        sys.exit(0)
sys.exit(1)
PY
)"
  jq -e --arg desc "$expected_desc" '
    [.. | strings] | join("\n") | split("\n") |
    map(select(startswith("- find-docs:"))) |
    length == 1 and
    (.[0] | startswith("- find-docs: " + $desc + " (file:"))
  ' >/dev/null
}

install_and_check 'Fresh install'
assert_codex_default_config
snapshot >/tmp/first
install_and_check 'Unchanged reinstall'
snapshot >/tmp/second
diff -u /tmp/first /tmp/second
printf 'model = "watch-user"\nmodel_verbosity = "low"\n[features]\nomit_skill_descriptions = true\n' >.codex/config.toml
printf '{"env":{"WATCH_USER":"preserved"}}\n' >.claude/settings.json
install_and_check 'User settings'
grep -Fx 'model = "watch-user"' .codex/config.toml
assert_codex_default_config
compgen -G '.codex/config.toml.backup-*' >/dev/null
jq -e '.env.WATCH_USER == "preserved" and (.hooks.PreToolUse | length > 0)' .claude/settings.json
# Running Codex creates transient command links in its home. Do it after comparison.
bash -lic 'codex --version'
bash -lic 'codex debug prompt-input' | assert_codex_find_docs_prompt "$repo/skills/find-docs/SKILL.md"
echo 'Ubuntu installer watch passed.' || true
WATCH
