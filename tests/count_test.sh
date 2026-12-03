#!/bin/sh
# count_test.sh STORE C-B: the B count kernel against every source in a store (bytes and names) and against the C
# kernel on the edges (empty, shorter than each order, every byte value, random bytes).
# Usage (from the repository): sh tests/count_test.sh STORE C-B
set -e
store=$1; cb=$2
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
sh "$here/build.sh" "$here/count.b" "$work/count"
ok=0; bad=0
for t in "$store"/*.txt; do
  name=$(basename "$t" .txt)
  [ -f "$store/$name.cnt" ] || continue
  got=$("$work/count" "$t" "$work/x.cnt")
  if [ "$got" = "$name" ] && cmp -s "$work/x.cnt" "$store/$name.cnt"; then ok=$((ok+1)); else bad=$((bad+1)); echo "DIFFERS: $name (B says $got)"; fi
done
echo "store: $ok sources identical to the byte with their names, $bad differ"
e_ok=0; e_bad=0
edge() {     # $1: a file
  "$work/count" "$1" "$work/b.cnt" > "$work/b.name"
  "$cb" count "$1" "$work/c.cnt" > /dev/null
  if cmp -s "$work/b.cnt" "$work/c.cnt" && [ "$(cat "$work/b.name")" = "$("$cb" chash "$work/c.cnt" | grep -o '[0-9a-f]\{16\}' | head -1)" ]; then
    e_ok=$((e_ok+1)); else e_bad=$((e_bad+1)); echo "DIFFERS: $2"; fi
}
: > "$work/e"; edge "$work/e" "empty"
for k in 1 2 3 4 5 6 7; do head -c $k /dev/urandom > "$work/r$k"; edge "$work/r$k" "random, $k bytes"; done
printf 'aaaaaaaaaaaaaaaa' > "$work/a"; edge "$work/a" "one symbol repeated"
python3 -c 'import sys; sys.stdout.buffer.write(bytes(range(256))*3)' > "$work/all"; edge "$work/all" "every byte value"
head -c 200000 /dev/urandom > "$work/rnd"; edge "$work/rnd" "200,000 random bytes"
head -c 300000 /dev/zero > "$work/z"; edge "$work/z" "300,000 zeroes"
echo "edges against C: $e_ok identical, $e_bad differ"
[ $bad -eq 0 ] && [ $e_bad -eq 0 ]
