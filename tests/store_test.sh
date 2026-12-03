#!/bin/sh
# store_test.sh STORE C-B: the B reader against a state of several sources, following their texts, to the byte
# against `b store send` / `b store receive`, both ways. Stores of 1, 3, 10 sources and every source of STORE;
# messages: a source outside the store, a source's own text, the same edited (so following meets and loses its
# place), and two sources joined.
# Usage (from the repository): sh tests/store_test.sh STORE C-B
set -e
store=$1; cb=$2
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
sh "$here/build.sh" "$here/ssend.b" "$work/ssend"
sh "$here/build.sh" "$here/sreceive.b" "$work/sreceive"
ok=0; bad=0
names=$(cd "$store" && ls *.cnt | sed 's/\.cnt$//')
pick() { echo "$names" | head -n "$1"; }
case_() {     # dir message label
  set -- "$1" "$2" "$3" $(for nm in $(cd "$1" && ls *.cnt | sed 's/\.cnt$//'); do echo "$1/$nm.cnt $1/$nm.txt"; done)
  d=$1; m=$2; label=$3; shift 3
  "$cb" store send "$d" "$m" "$work/c.bm" > /dev/null
  "$work/ssend" "$m" "$work/b.bm" "$@" > /dev/null
  "$work/sreceive" "$work/c.bm" "$work/b.out" "$@" > /dev/null
  "$cb" store receive "$d" "$work/b.bm" "$work/c.out" > /dev/null
  if cmp -s "$work/c.bm" "$work/b.bm" && cmp -s "$work/b.out" "$m" && cmp -s "$work/c.out" "$m"; then ok=$((ok+1))
  else bad=$((bad+1)); echo "DIFFERS: $label"; fi
}
for k in 1 3 10 all; do
  d="$work/s$k"; mkdir -p "$d"
  if [ "$k" = all ]; then list=$names; else list=$(pick $k); fi
  for nm in $list; do cp "$store/$nm.cnt" "$store/$nm.txt" "$d/"; done
  first=$(echo "$list" | head -1); outside=$(echo "$names" | tail -1); second=$(echo "$list" | tail -1)
  # the source's own text, edited: a line changed every 40 lines
  awk 'NR % 40 == 7 { print "-- changed --"; next } { print }' "$store/$first.txt" > "$work/edited"
  cat "$store/$first.txt" "$store/$second.txt" > "$work/joined"
  [ "$k" = all ] || case_ "$d" "$store/$outside.txt" "$k sources: a source outside"
  case_ "$d" "$store/$first.txt" "$k sources: a source's own text"
  case_ "$d" "$work/edited" "$k sources: a source's text, edited"
  case_ "$d" "$work/joined" "$k sources: two sources joined"
done
echo "store: $ok cases identical both ways, $bad differ"
[ $bad -eq 0 ]
