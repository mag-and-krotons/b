#!/bin/sh
# meet_test.sh STORE C-B: nodes meeting on this machine (127.0.0.1), each with its own new key and part of STORE.
# Three meetings: a B node reaches a C node; a C node reaches a B node; a B node reaches a B node. After each, both
# must be in the same state, hold the union of what they held, every received file must equal the original, and
# each must know the other as a peer. A fourth: a B node claiming an id it does not hold the key for is refused.
# Usage (from the repository): sh tests/meet_test.sh STORE C-B
set -e
store=$(cd "$1" && pwd); cb=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
sh "$here/build.sh" "$here/meet.b" "$work/bmeet"
names=$(cd "$store" && ls *.cnt | sed 's/\.cnt$//')
ok=0; bad=0
fill() { mkdir -p "$1"; for nm in $(echo "$names" | sed -n "$2"); do cp "$store/$nm.cnt" "$store/$nm.txt" "$1/"; done; }
state() { "$cb" store state "$1" | cut -d' ' -f2 | tr -d ':'; }
check() {     # dirA dirB label (a B node's store is woken first: what it holds as remainder, rebuilt)
  for d in "$1" "$2"; do case "$(basename "$d")" in b*) "$work/bmeet" "$d" wake > /dev/null;; esac; done
  sa=$(state "$1"); sb=$(state "$2"); good=1
  [ "$sa" = "$sb" ] || { echo "  states differ: $sa $sb"; good=0; }
  for log in "$work/l.log" "$work/r.log"; do
    said=$(grep -o "state [0-9a-f]\{16\}" "$log" | cut -d' ' -f2)
    [ -z "$said" ] || [ "$said" = "$sa" ] || { echo "  a B node named its state $said"; good=0; }
  done
  for d in "$1" "$2"; do
    for f in "$d"/*.txt; do nm=$(basename "$f" .txt)
      case "$nm" in *[!0-9a-f]*) continue;; esac
      cmp -s "$f" "$store/$nm.txt" && cmp -s "$d/$nm.cnt" "$store/$nm.cnt" || { echo "  $d/$nm differs from the original"; good=0; }
    done
    [ -s "$d/peers.txt" ] || { echo "  $d knows no peer"; good=0; }
  done
  if [ $good = 1 ]; then ok=$((ok+1)); echo "$3: same state $sa, $(ls "$1"/*.cnt | wc -l) sources each"; else bad=$((bad+1)); echo "DIFFERS: $3"; fi
}
port=7810
meet() {      # listener-kind listener-dir reacher-kind reacher-dir
  port=$((port+1))
  if [ "$1" = C ]; then ( "$cb" meet "$2" --listen $port --for 10 > "$work/l.log" 2>&1 ) &
  else ( "$work/bmeet" "$2" listen $port 3 127.0.0.1:$port > "$work/l.log" 2>&1 ) & fi
  python3 -c 'import time; time.sleep(0.5)'
  if [ "$3" = C ]; then "$cb" meet "$4" --reach 127.0.0.1:$port > "$work/r.log" 2>&1 || true
  else "$work/bmeet" "$4" reach 127.0.0.1 $port > "$work/r.log" 2>&1 || true; fi
  wait
  sed "s/^/    /" "$work/l.log" "$work/r.log" | grep -E "met|state" || true
}
fill "$work/c1" 1,12p; fill "$work/b1" 8,20p; meet C "$work/c1" B "$work/b1"; check "$work/c1" "$work/b1" "B reaches C"
fill "$work/b2" 1,12p; fill "$work/c2" 8,20p; meet B "$work/b2" C "$work/c2"; check "$work/b2" "$work/c2" "C reaches B"
fill "$work/b3" 1,30p; fill "$work/b4" 25,68p; meet B "$work/b3" B "$work/b4"; check "$work/b3" "$work/b4" "B reaches B"
# an impostor: a C node claiming the id of the B node it meets cannot sign for it
fill "$work/b5" 1,3p; fill "$work/c5" 2,5p
"$work/bmeet" "$work/b5" listen 1 0 > /dev/null 2>&1 || true            # makes b5's key
port=$((port+1)); ( "$work/bmeet" "$work/b5" listen $port 3 > "$work/l.log" 2>&1 ) &
python3 -c 'import time; time.sleep(0.5)'
B_CLAIM=$(head -c 64 "$work/b5/node.id") "$cb" meet "$work/c5" --reach 127.0.0.1:$port > /dev/null 2>&1 || true
wait
if grep -q "could not prove" "$work/l.log" && [ "$(ls "$work/b5" | grep -c '^[0-9a-f]\{16\}\.txt$')" = 3 ]; then ok=$((ok+1)); echo "an impostor is refused: nothing taken"
else bad=$((bad+1)); echo "DIFFERS: an impostor was not refused"; cat "$work/l.log"; fi
echo "meet: $ok of 4 as they must be, $bad not"
[ $bad -eq 0 ]
