# 0008. fnm could displace nvm's Node on macOS

- **Found:** 2026-11-11, in PR #5 (review)
- **Fixed in:** PR #5
- **Area:** `shell/common.sh`
- **Rule:** `AGENTS.md` "Safety Defaults" (shared shell code that puts one platform's install location on `PATH` must guard it to that platform)
- **Class:** [PATH shadowing in the shared shell block](classes.md#path-shadowing-in-the-shared-shell-block)

## Symptom

On a Mac whose own rc also runs `fnm env`, adding fnm to the shared shell block would have made fnm's Node win over the nvm-managed Node that macOS uses.

## Cause

fnm is Ubuntu's Node manager, but the managed shell block is shared by both platforms. To make `fnm use` take effect, the block moves fnm's per-shell bin to the front of `PATH`, ahead of other Node directories such as fnm's `default` alias bin. The block builds the final order by moving directories to the front one at a time, so whichever moves last wins; a fnm bin moved after nvm's bin lands ahead of nvm's Node on any machine that loads both.

## Fix

fnm's per-shell bin is moved before nvm's bin in the ordering loop, so it lands at lower priority and a shell that loads both keeps nvm's Node, as before the block loaded fnm. The block loads fnm only when fnm's data directory holds an executable fnm, so a Mac without fnm there is unaffected either way.

Since PR #20 nvm is no longer part of the bootstrap: both platforms use fnm, the shell block no longer loads nvm, and it deliberately puts fnm's Node ahead of an nvm Node a user's own rc loads (D0032). This fix and its test were removed with nvm; the lesson below still applies to every manager the shared block loads.

## How to avoid it

When shared shell code puts one platform's tool on `PATH`, check what it displaces on the other platform, and test the case where both platforms' managers are loaded.
