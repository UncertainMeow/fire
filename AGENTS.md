# AGENTS.md — the contract for any agent handing Kellen something to run or read

Kellen never copies a path or a command from a terminal. You do the path handling.

1. **Queue it:** `fire add <absolute-path-or-url> "<what it is, ≤ 10 words>"` — `~/ops/bin/fire` is on PATH.
   It prints `queued: fire 417 → <path>`. **That three-digit code is the entry's name, forever.** Quote it.
   fire picks a free code under a lock, so several agents can add at once. To pick your own: `fire add -c 417 …`
   (refused if 417 is in the queue or was ever issued).
2. **Still show it in chat:** the path, what it does in 2–3 lines, the key lines (whole script if short).
   He reviews before running and reads sessions back at night. Then say: *"queued; run `fire 417`"* (or
   `fire open 417`, `fire show 417`, `APPLY=1 fire 417`), with the code `fire add` printed.
   **Never** say `fire`, `fire 1`, `fire N` or "the newest one". There are no positions and no default entry.
3. **Never** paste a snippet with a placeholder (`<TOKEN>`, "put your key here"). Scripts fetch their own
   secrets at runtime (1Password / OP Connect). If a secret is missing, the script aborts naming the
   1Password item to create; the command Kellen runs does not change.
4. **Never** create a path with a space in it. Date-first names: `YYYY-MM-DD-topic`.
5. **Dry run by default**, `APPLY=1` to write. `fire 417` with no env must be safe. (A bare `fire` only lists.)
6. If the command changes (not just the file), say so: "the command is now `APPLY=1 SEARCH=1 fire 417`".
7. Multi-line text he must paste into another app (a web console, a form): `pbcopy < file` and say
   "it's on your clipboard". Not chat.

8. **Remove only your own entries, by code:** `fire rm 417`. Never `fire clear` (it refuses outside a terminal).
   Never edit the queue file by hand.

Queue file: `~/.local/share/fire/queue.tsv` (`code ⇥ epoch ⇥ path ⇥ note`). Paths only. Never a token.
