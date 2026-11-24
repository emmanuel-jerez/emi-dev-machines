# 0003. A Linux Go PATH entry shadowed Homebrew's Go on macOS

- **Found:** 2026-11-11, in PR #2 (review)
- **Fixed in:** PR #2
- **Area:** `shell/common.sh`
- **Rule:** `AGENTS.md` "Safety Defaults" (shared shell code that puts one platform's install location on `PATH` must guard it to that platform)
- **Class:** [PATH shadowing in the shared shell block](classes.md#path-shadowing-in-the-shared-shell-block)

## Symptom

On a Mac, `go` would have resolved to a stale toolchain even though the macOS installer had just run `brew upgrade go`.

## Cause

To stop an old apt `golang-go` in `/usr/bin` from shadowing the go.dev toolchain, the managed shell block moved `/usr/local/go/bin` ahead of `/usr/bin` whenever that directory existed. The block is shared by bash and zsh on both platforms. On macOS, `/usr/local/go` is where an old go.dev `.pkg` install lives, so the same entry put that stale toolchain ahead of Homebrew's upgraded Go.

## Fix

The block adds `/usr/local/go/bin` only when `OSTYPE` is `linux*`. Checking `OSTYPE`, which bash and zsh both set, avoids running `uname` on every shell start.

## How to avoid it

Guard every platform-specific `PATH` entry in shared shell code to its platform, and check what the same directory holds on the other platform.
