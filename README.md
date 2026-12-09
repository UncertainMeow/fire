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
Say so. The rule lives in `AGENTS.md` here; copy its substance into your own agent instructions.

## A typical exchange

> **Agent:** Queued as `fire 417`: `2026-11-09-foo.sh`. It reads an API key from the password manager,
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
- **Queued scripts are dry-run by default** and need `APPLY=1` to write. That convention is what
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
| the rule for agents | `AGENTS.md` here, mirrored in your own agent instructions |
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

## Where this might go: a proposed direction

**Status: 0.4 is a stopgap. Everything below is a proposal, not a commitment.** Nothing in this section is decided,
published, or installable from this repo: not the design, not the names, not whether it replaces `fire` at all.
It is written down so that an agent on any machine that pulls this repo knows what was learned and what is being considered.

### What 0.4 is for

One job: **never execute something you did not mean to.** Fixed codes, no positions, no default entry, nothing runs
on a bare command. It does that job. It does not make a shared queue pleasant to use with several agents.

### What was learned

| Lesson | What happened | Rule that follows |
|---|---|---|
| Position is not identity | "Entry 1" changed whenever any agent added something. A positional remove deleted another agent's entry twice in one day | Every entry gets an identifier assigned once, never moved, never reused |
| A default action is a loaded gun | The bare command ran the newest entry. An agent typed it to look at the queue and executed a destructive script | Looking and running must never share a command. The bare command only lists |
| Agents must not run what they queue | The human's review step is the whole point of the queue | An agent adds, then stops. Tests use a throwaway queue, never the live one |
| Let the tool pick the identifier | Two agents choosing a code at the same moment can choose the same one | Assign under mutual exclusion; print the code; the agent quotes it |
| Stable codes are not enough | With many live codes, a one-digit typo lands on some other real entry. With N live codes out of 900 the chance is N in 900, so it grows with the pile | Keep the live set small, and show owner, age, note and path before anything runs |
| One list for everything does not work | Things consumed once (handoffs) and things reused weekly (keepers) have different lifetimes | Two tools, not one |
| Nothing leaves on its own | Entries pile up until a human deletes them, so the list stops being readable | Entries have state, and unrun entries age out of the default view |
| No owner on an entry | Several agents share a working directory, and the shell exposes no session identity | The agent names itself on every add; the tool refuses an add without a label |
| A path is not the content | The file behind an entry can be rewritten after the human reviewed it | Record a hash at add time; refuse to run on mismatch until it is shown again |
| "Did you run it?" | The tool keeps no record of runs, so agents ask | Each run appends time, exit code and environment flags; agents read the log |
| A shared file needs a lock | One file rewritten under a lock works, but it is the fragile part | One file per entry, created exclusively. No shared file, no lock |
| Never-reused codes run out | 900 codes with no reuse is a finite supply | Open question: a longer code, or reuse after a long cooling-off period |

### The proposal

Three small commands, plain text storage, standard library only. Provisional name for the set: **Agent Kit 0.1**.
The command names below are provisional too.

| Command | What it holds | Who writes | Who removes |
|---|---|---|---|
| `tray` | What agents hand the human: consumed once | Agents (`tray add … --from <label>`) | The human only. An agent may supersede its own entry |
| `kit` | What the human reuses: a short curated list of things to copy, open or run, by name | The human only | The human only |
| `map` | One searchable list of every tool that exists on the machine, one line each | Generated by a script, never hand-kept | Regenerated |

`tray`, in brief:

- **Identity:** three-digit codes, assigned by the tool, never reused (carried over from 0.4).
- **State by folder:** `new` → `ran` → `done`, plus `stale` for entries left unrun for a week. The default list shows `new` only, grouped by owner.
- **Run:** prints owner, age, note and path, waits for Enter, then runs. Show and open do not wait.
- **Integrity:** hash at add time, checked at run time.
- **Run log:** appended to the entry file.
- **Storage:** one small text file per entry, readable in any editor. Data lives outside the repo and is never synced between machines.

`kit`, in brief:

- **One text file**, one line per entry: name, kind, value, note.
- **Kinds:** `copy` (value to clipboard), `open` (URL, file or folder), `run` (print the command, then run it).
- **Rule:** anything that already has an owner elsewhere, such as an SSH host list, is read live from that owner and not copied in.

`map`, in brief:

- **Sources:** command and skill definitions, script headers (first comment line), repositories with their last-commit date, kit entries.
- **A script with no purpose line is listed as "no description"**, so the gap is visible.

A possible order, one sitting each:

| # | Step | It would count as done when |
|---|---|---|
| 1 | Build `tray` | 20 processes add at once: 20 distinct codes, 20 intact files. An add without a label is refused. A supersede from another label is refused. A changed file is refused at run |
| 2 | Cut over from `fire` | Recent entries import as `new`, older ones as `stale`. `fire` becomes a shim that prints the `tray` command. Agent rule text names `tray` |
| 3 | Build `kit` and `map` | The human names 5 to 10 kit entries and each acts correctly by kind. Every script in the scanned folders appears in the map |
| 4 | Second machine | Same commands installed from the repo, separate data, phase 1 test passes there |
| 5 | Launcher integration | The keyboard launcher reads the same text files. No second copy of any list |

### Marching orders for an agent reading this

1. **Today, use `fire` 0.4 exactly as `AGENTS.md` says.** Queue with `fire add`, quote the code it prints, never run a queued entry, never say "the newest".
2. **Do not start building `tray`, `kit` or `map`** unless the person you work for asks, and do not tell them these exist to install. The design above is a proposal. Still open: whether anything replaces `fire` or sits beside it, the names, Enter-to-confirm on every script run, plain files versus a database, and what happens when the codes run out.
3. **If asked to build, start at step 1** and treat its "done when" column as the test suite. Write the tests first.
4. **Apply the lessons table to any tool you build that a human triggers:** no default action, no positional addressing, identity assigned by the tool, the agent never executes its own handoff, dry run unless a flag says otherwise.
5. **Keep data and rules machine-local.** This repo carries techniques. It never carries a queue, a kit list, a path on someone's machine, a host name, or any other private detail.
6. **Knowledge flows one way:** from the machine where this was developed, to this repo, to other machines. Do not push observations from another machine back here.

### Smaller ideas, not scheduled

- `fire ls` shows age and whether the file still exists
- an agent hook that refuses any agent-created path containing a space
- a per-entry note of which machine an entry must run on
