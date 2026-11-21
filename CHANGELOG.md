# Changelog

## 0.4.0 — 2026-11-19 — codes, not positions (stopgap)
- **Every entry has a fixed three-digit code (100-999).** Random, assigned by `fire add` under a lock, printed as
  `queued: fire 417 → <path>`. `fire add -c 417 …` takes a chosen code if it is free. Codes are never reissued
  (`used-codes` beside the queue).
- **Nothing is positional any more.** `fire 1`, `fire 2`, `fire open 3` refuse. Adding or removing an entry moves nothing.
- **Nothing runs by default.** Bare `fire` lists the queue. `show` / `edit` / `open` / `path` / `rm` require a code.
- Concurrent writers: `mkdir` lock around add / rm / clear; rewrites go through a temp file and `mv`.
- `fire rm 417 [418…]` removes by code. `fire clear` only works typed at a terminal, asks, and keeps a copy.
- Queue format is now `code ⇥ epoch ⇥ path ⇥ note`; an old three-column queue is migrated in place on first use.
- Why: positional numbers shifted whenever any agent added an entry, and a positional `rm` deleted the wrong
  entry twice in one day. This is a stopgap, not the redesign.

## 0.3.0 — 2026-11-09 — public
- Portable: queue default `~/.local/share/fire/queue.tsv` (XDG), Linux fallbacks for open/clipboard, `install.sh`.
- Guardrails for a public repo: `fire add` refuses non-paths and token-looking notes; `.gitignore` for secret-shaped
  files; `.githooks/pre-commit` secret/IP/domain/email scanner with no bypass; GitHub push protection on.

## 0.2.0 — 2026-11-09
- `fire show n` (bat, numbered), `fire edit n` (nano; `FIRE_EDITOR` override), `fire version`.
- Bare `fire n` on a non-script opens it instead of erroring.
- `FIRE_QUEUE` env override; repo at `~/dev/fire`, `~/ops/bin/fire` is a symlink.
- README, AGENTS.md (agent contract), test.sh.

## 0.1.0 — 2026-11-09
- First version, written in session after Kellen described losing >1 h/day to copying paths and
  commands out of the terminal. `fire`, `fire ls`, `fire N`, `fire open`, `fire path`, `fire add`,
  `fire rm`, `fire clear`. Env passthrough. Queue at `~/ops/.fire/queue.tsv`.
- `~/.zshrc`: `alias fire='nocorrect fire'` (zsh `correct_all` offered `file`).
