#!/usr/bin/env bash
# Self-test for fire. Uses a throwaway queue; never touches the real one. Run: ./test.sh
set -euo pipefail
here="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
qdir="$(mktemp -d)"; export FIRE_QUEUE="$qdir/queue.tsv"
F="${FIRE_UNDER_TEST:-$here/fire}"; pass=0; fail=0
ok()   { pass=$((pass+1)); echo "ok   $1"; }
bad()  { fail=$((fail+1)); echo "FAIL $1"; }
code() { sed -n 's/^queued: fire \([0-9][0-9][0-9]\) .*/\1/p'; }   # the code `fire add` printed
tmp="$(mktemp -d)"; mkdir -p "$tmp/dir with space"; marker="$tmp/ran"
printf '#!/usr/bin/env bash\necho "ran with APPLY=${APPLY:-unset}"; touch "%s"\n' "$marker" > "$tmp/dir with space/s.sh"
echo "doc" > "$tmp/dir with space/a doc.md"

[ "$("$F" ls)" = "fire: queue is empty" ] && ok "empty queue message" || bad "empty queue message"
d="$("$F" add "$tmp/dir with space/a doc.md" "a doc" | code)"
s="$("$F" add "$tmp/dir with space/s.sh" "a script" | code)"
[[ "$d" =~ ^[1-9][0-9][0-9]$ && "$s" =~ ^[1-9][0-9][0-9]$ && "$d" != "$s" ]] && ok "add prints two distinct 3-digit codes ($d, $s)" || bad "add codes: '$d' '$s'"
[ "$("$F" ls | wc -l | tr -d ' ')" = "2" ] && ok "two entries listed" || bad "two entries listed"
"$F" ls | grep -q "^$s  .*s\.sh  a script$" && ok "ls shows code, path, note" || bad "ls format"

# nothing positional, nothing by default
out="$("$F" 2>&1)"; [ ! -e "$marker" ] && grep -q "nothing ran" <<<"$out" && ok "bare fire lists and runs nothing" || bad "bare fire: $out"
out="$(APPLY=1 "$F" 2>&1)"; [ ! -e "$marker" ] && ok "APPLY=1 bare fire runs nothing" || bad "APPLY=1 bare fire ran something"
for n in 1 2 01 001 42 1000; do "$F" "$n" >/dev/null 2>&1 && bad "fire $n should fail" || true; done
[ ! -e "$marker" ] && ok "fire 1 / 2 / 01 / 001 / 42 / 1000 refuse and run nothing" || bad "a positional number ran the script"
for v in show open path edit rm; do FIRE_EDITOR=true "$F" "$v" >/dev/null 2>&1 && bad "fire $v with no code should fail" || true; FIRE_EDITOR=true "$F" "$v" 1 >/dev/null 2>&1 && bad "fire $v 1 should fail" || true; done
[ "$("$F" ls | wc -l | tr -d ' ')" = "2" ] && ok "show/open/path/edit/rm need a code (no default, no position)" || bad "a verb without a code changed the queue"
free=100; while [ "$free" = "$d" ] || [ "$free" = "$s" ]; do free=$((free+1)); done
"$F" "$free" >/dev/null 2>&1 && bad "unknown code should fail" || ok "unknown code exits non-zero"

# by code
out="$("$F" "$s" 2>&1)"; grep -q "ran with APPLY=unset" <<<"$out" && [ -e "$marker" ] && ok "fire <code> runs that script (spaces in path)" || bad "fire <code>: $out"
out="$(APPLY=1 "$F" "$s" 2>&1)"; grep -q "APPLY=1" <<<"$out" && ok "env passes through" || bad "env passthrough: $out"
if command -v pbpaste >/dev/null; then clip="$(pbpaste)"; "$F" path "$d" >/dev/null; [ "$(pbpaste)" = "$tmp/dir with space/a doc.md" ] && ok "fire path copies exact path, no newline" || bad "fire path"; printf '%s' "$clip" | pbcopy; fi
"$F" show "$d" | grep -q "^── fire $d " && ok "fire show prints header" || bad "fire show"

# codes are stable and never reissued
n="$("$F" add "$tmp/dir with space/a doc.md" "newer" | code)"
"$F" show "$d" | grep -q "a doc$" && "$F" ls | grep -q "^$s  .*a script$" && ok "adding an entry moves no existing code" || bad "codes moved after add"
"$F" rm "$n" >/dev/null; "$F" ls | grep -q "^$n " && bad "rm by code" || ok "rm drops exactly that code"
"$F" ls | grep -q "^$d " && "$F" ls | grep -q "^$s " && ok "rm leaves the other codes alone" || bad "rm touched other entries"
"$F" add -c "$n" "$tmp/dir with space/a doc.md" >/dev/null 2>&1 && bad "a removed code was reissued" || ok "a removed code is never reissued"
"$F" add -c "$d" "$tmp/dir with space/a doc.md" >/dev/null 2>&1 && bad "a live code was reissued" || ok "add -c refuses a code in use"
[ "$("$F" add -c "$free" "$tmp/dir with space/a doc.md" "picked" | code)" = "$free" ] && ok "add -c takes a free code" || bad "add -c free code"

# many agents at once
for i in $(seq 1 25); do "$F" add "$tmp/dir with space/a doc.md" "parallel $i" >/dev/null & done; wait
[ "$(grep -c 'parallel' "$FIRE_QUEUE")" = "25" ] && [ -z "$(cut -f1 "$FIRE_QUEUE" | sort | uniq -d)" ] && ok "25 parallel adds: 25 rows, every code distinct" || bad "parallel adds collided"
[ ! -e "$FIRE_QUEUE.lock" ] && ok "no lock left behind" || bad "stale lock"

# old-format queue migrates in place
export FIRE_QUEUE="$qdir/old.tsv"
printf '1794234666\t/x/one.sh\tfirst note\n1794234667\thttps://example.com/a\t\n1794234668\t/x/dir with space/three.md\tthird\n' > "$FIRE_QUEUE"; cp "$FIRE_QUEUE" "$qdir/old.orig"
"$F" ls >/dev/null
[ "$(cut -f2- "$FIRE_QUEUE")" = "$(cat "$qdir/old.orig")" ] && [ -z "$(cut -f1 "$FIRE_QUEUE" | grep -v '^[1-9][0-9][0-9]$')" ] && [ -z "$(cut -f1 "$FIRE_QUEUE" | sort | uniq -d)" ] && ok "old queue migrates: rows intact, unique codes" || bad "migration"
cp "$FIRE_QUEUE" "$qdir/once"; "$F" ls >/dev/null; cmp -s "$FIRE_QUEUE" "$qdir/once" && ok "migration is idempotent" || bad "migration ran twice"

"$F" clear </dev/null >/dev/null 2>&1 && bad "clear without a terminal should refuse" || ok "clear refuses without a terminal"
[ -s "$FIRE_QUEUE" ] && ok "refused clear left the queue alone" || bad "clear emptied the queue"
"$F" bogus >/dev/null 2>&1 && bad "unknown command should fail" || ok "unknown command exits non-zero"
"$F" help | grep -q "fire 417" && ok "help prints" || bad "help"
command rm -r -- "$tmp" "$qdir"
echo "----"; echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
