# fire

**Run, open, read or edit the thing an agent just handed you, without ever copying a path.**

You type a few characters. The agent does the typing of paths. That is the whole idea.

Every entry has a **fixed three-digit code**. The code is assigned when the entry is added and never changes:
not when something newer is queued, not when something else is removed. There is no "entry 1" and no "newest".

```
fire             list what is queued: code, path, note (runs nothing)
fire 417         run 417
fire show 417    read 417 in the terminal, numbered lines
fire edit 417    change 417 in nano, then `fire 417`
fire open 417    open 417 in its normal Mac app (doc, folder, URL)
fire path 417    put 417's exact path on the clipboard for another app
fire rm 417      drop 417 (nothing else moves)
```

## Install

```
git clone https://github.com/UncertainMeow/fire.git ~/dev/fire
~/dev/fire/install.sh
```

Puts a symlink in `~/.local/bin`, turns on the repo's commit-time secret guard, and tells you if PATH or a
zsh alias needs a line. macOS and Linux. Nothing is downloaded beyond the clone; `fire` is one bash script.

## Why this exists

Copying a path or a command out of a terminal is unreliable: wrapped lines, a trailing period from the
end of a sentence, a stray space, Mac paths with spaces that need quoting, a zoom level you can't read.
The author estimated more than an hour a day lost to exactly that. `fire` removes the copy step.
The agent queues the path; you refer to it by its code.

## The contract

**Agent side.** Every time an agent makes something for you to run or look at, it:

1. runs `fire add <path> "<what it is>"`, which prints the code it assigned (`queued: fire 417 → …`), and
2. still shows you, in the chat, the path, what the thing does in two or three lines, and the key lines
   (or the whole script if short), then says: **"queued; run `fire 417`"** (or `fire open 417`, etc).

You review before you run. You can read the whole queue back at night with `fire ls` and `fire show 417`.
A code in an old chat still means the same entry, or nothing at all if you removed it. Never a different one.

**Your side.** You type one of the commands above. Nothing else.

If an agent hands you a snippet with a placeholder in it, or a path to copy, it has broken the contract.
Say so. The rule lives in `~/.claude/CLAUDE.md` ("How to work with me") and in `AGENTS.md` here.

## A typical exchange

> **Agent:** Queued as `fire 417`: `~/ops/plans/2026-11-09-foo.sh`. It reads the Tailscale key from 1Password,
> validates the policy, and saves it. Dry run by default. Run `fire 417`; then `APPLY=1 fire 417` to apply.
>
> **You:** `fire show 417` … looks right … `fire 417` … output looks right … `APPLY=1 fire 417`
>
> **Agent:** Changed line 40 to also back up the search paths.
>
> **You:** `APPLY=1 fire 417` (same command; the file changed, not the command)

## Rules of thumb

- **Bare `fire` runs nothing.** It lists the queue. Something runs only when you type its code.
- **`fire 417` prints the path and note first.** Read that line.
- **Scripts in `~/ops/plans/` are dry-run by default** and need `APPLY=1` to write. That convention is what
  makes `fire 417` safe. `fire` adds no safety of its own.
- **Environment flags pass straight through:** `APPLY=1 SEARCH=1 fire 417`.
- **Not a script?** `fire 417` on a doc or folder just opens it.
- **Codes never shift and are never reissued.** Order in `fire ls` (newest first) means nothing.
- **Several agents can add at once.** `fire add` takes a lock and picks a free code. An agent that wants a
  particular code uses `fire add -c 417 …`; fire refuses a code that is in the queue or was ever used.

## Editing

`fire edit 417` opens nano. Save: `Ctrl+O`, `Enter`. Quit: `Ctrl+X`. Then `fire 417` runs the edited file.
Prefer another editor: `FIRE_EDITOR=nvim fire edit 417` for one run, or `export FIRE_EDITOR=nvim` in your shell.

## Where things live

| What | Where |
|---|---|
| the command | `fire` in this repo, symlinked into `~/.local/bin` by `install.sh` |
| the queue | `~/.local/share/fire/queue.tsv`, one line per entry: `code ⇥ epoch ⇥ path ⇥ note`. Plain text, outside the repo. `used-codes` beside it lists every code ever issued. Override: `FIRE_QUEUE=…` |
| the rule for agents | `AGENTS.md` here (and, on Kellen's Mac, `~/.claude/CLAUDE.md`) |
| self-test | `./test.sh` |

The queue is **not** a secret store. Paths only. Never queue a token.

## What keeps secrets out of this repo

This repo is public. Four layers, none optional:

1. **The queue lives outside the repo** and holds paths only. `fire add` refuses anything that is not a path
   or URL, and refuses a note that looks like a token.
2. **`.gitignore`** drops `.env*`, keys, certificates, anything named `*secret*`/`*token*`/`*credentials*`, and
   the queue file itself.
3. **A pre-commit hook** (`.githooks/pre-commit`, enabled by `install.sh`) scans every added line for token
   shapes (GitHub, Slack, Tailscale, AWS, 1Password, OpenAI/Anthropic, Telegram bot, JWTs, private keys),
   private IPs (`10.`, `192.168.`, Tailscale `100.64-127`), the lab domains, and email addresses. It refuses the
   commit and prints the line. There is deliberately no bypass flag.
4. **GitHub secret scanning + push protection** are enabled on the repo, so a push with a known token shape is
   rejected server-side even if a clone skipped the hook.

If you ever do commit a secret: it is compromised the moment it is pushed. Revoke it first, then rewrite history.

## Housekeeping

- `fire rm 417` drops one entry (`fire rm 417 418` drops two). Entries are never removed automatically.
- `fire clear` empties the queue. It only works typed at a terminal, asks first, and leaves a copy beside the queue.
- `fire version`, `fire help`.

## Troubleshooting

- **`zsh: correct 'fire' to 'file' [nyae]?`** Your shell has `correct_all`. `~/.zshrc` has
  `alias fire='nocorrect fire'` (added 2026-11-09). Open a new tab if you still see it.
- **`command not found: fire`** `~/.local/bin` must be on PATH. `./install.sh` prints the line to add if not.
- **`fire: no entry 417 (fire ls)`** That entry was removed. Codes do not move.
- **`fire: … needs a three-digit code`** You typed `fire 1`, `fire open`, or similar. Positions are gone. `fire ls`.
- **Path with spaces opens the wrong thing** Report it. The queue stores the path verbatim and every
  command quotes it; that would be a bug.

## Roadmap

See `CHANGELOG.md` for what exists. Ideas, roughly in order:

- `[easy]` `o` as a two-letter alias for `fire open`
- `[easy]` `fire ls` shows age ("3 min ago") and whether the file still exists
- `[easy]` agents open docs for you directly (`open <file>`) instead of queueing them
- `[med]` a Claude Code hook that refuses any agent-created path containing a space
- `[med]` `fire log`: what was run when, with exit code (append-only)
- `[med]` per-entry note of which machine it must run on (newton vs. a lab host)
- `[hard]` `fire` on a lab host: queue synced over the tailnet so the same numbers work everywhere
