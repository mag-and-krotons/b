#!/bin/sh
# model_test.sh STORE C-B: the B reader (send.b, receive.b) against the C kernel, both ways, to the byte.
# For each case: B's message must equal C's; B must read C's message back to the text; C must read B's.
# Cases: every source in the store as a message against the next source's state (growing), the same with the state
# still, and edges (empty message, one byte, a byte repeated, random bytes, the message against its own counts,
# against an empty state).
# Usage (from the repository): sh tests/model_test.sh STORE C-B
set -e
store=$1; cb=$2
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
sh "$here/build.sh" "$here/send.b" "$work/send"
sh "$here/build.sh" "$here/receive.b" "$work/receive"
ok=0; bad=0
check() {      # state message label [still]
  "$cb" send "$1" "$2" "$work/c.bm" $4 > /dev/null
  "$work/send" "$1" "$2" "$work/b.bm" $4 > /dev/null
  "$work/receive" "$1" "$work/c.bm" "$work/b.out" $4 > /dev/null
  "$cb" receive "$1" "$work/b.bm" "$work/c.out" $4 > /dev/null
  if cmp -s "$work/c.bm" "$work/b.bm" && cmp -s "$work/b.out" "$2" && cmp -s "$work/c.out" "$2"; then ok=$((ok+1))
  else bad=$((bad+1)); echo "DIFFERS: $3"; fi
}
set -- "$store"/*.txt; first=$1; prev=""
for t in "$@"; do
  name=$(basename "$t" .txt)
  [ -f "$store/$name.cnt" ] || continue
  if [ -n "$prev" ]; then
    check "$store/$prev.cnt" "$t" "$name against $prev, growing"
    check "$store/$prev.cnt" "$t" "$name against $prev, still" still
  fi
  prev=$name
done
s=$(basename "$first" .txt)
: > "$work/empty"; "$cb" count "$work/empty" "$work/empty.cnt" > /dev/null
printf 'x' > "$work/one"
head -c 5000 /dev/zero | tr '\0' 'a' > "$work/rep"
head -c 20000 /dev/urandom > "$work/rnd"
for m in empty one rep rnd; do
  check "$store/$s.cnt" "$work/$m" "$m against $s"
  check "$store/$s.cnt" "$work/$m" "$m against $s, still" still
  check "$work/empty.cnt" "$work/$m" "$m against an empty state"
done
check "$store/$s.cnt" "$first" "$s against its own counts"
echo "model: $ok cases identical both ways, $bad differ"
[ $bad -eq 0 ]
