#!/bin/sh
# self.sh: B checked by itself, with nothing but this repository and python3 (only to start B from nothing).
#   1. B from nothing: bcc.py and bas.py (stage 0) build the compiler and the assembler; those rebuild themselves
#      twice; the last two builds, and bin/, must be the same bytes.
#   2. The language: first.b (every act once), names.b (an act's names are its own), names_bad.b (refused); the
#      structure (band.b): every closing found by walking, as tests/band.expected says.
#   3. A store made of this repository's own texts: each counted twice, the same bytes and name both times.
#   4. Every reading, 1 to 8: messages carried and read back exactly, alone, against one source, against several,
#      a source's own text edited (so following meets and loses its place).
#   5. Two B nodes meeting on this machine (127.0.0.1), each with its own new key and part of that store, one also
#      holding a source under a name its counts do not give: that one skipped and never given; afterwards the same
#      state, each holding everything both held, every file equal to its original. At rest a store holds texts only (the
#      counts made when it wakes); one known almost entirely, as its remainder. Woken, a node gives every source exactly.
#      Asked, a node says the parts of a query that stand in what it holds (each where), and what follows its end.
#   6. One B node listening while three arrive in turn: it meets each, listens again after each, and stops when a
#      meeting changes nothing; every store then holds everything.
#   7. Three B nodes closing through whom they know: X meets Y and then Z (learning where each can be reached); then,
#      Y and Z listening, X meets everyone it knows, round after round, until a round changes nothing; all three
#      then hold everything.
# Usage (from the repository): sh tests/self.sh
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
fail() { echo "FAILED: $*"; exit 1; }
held() { ls "$1" | sed -n 's/^\([0-9a-f]\{16\}\)\.\(cnt\|txt\|rm\)$/\1/p' | sort -u | wc -l; }   # sources a store holds

# ---- 1. B from nothing ----
mkdir -p "$w/s1" "$w/s2" "$w/s3"
python3 "$here/bcc.py" "$here/bcc.b" -o "$w/s1/bcc" > /dev/null
python3 "$here/bcc.py" "$here/bas.b" -o "$w/s1/bas" > /dev/null
for s in 2 3; do
  p=$((s - 1))
  for x in bcc bas; do
    "$w/s$p/bcc" "$here/$x.b" "$w/$x.s" > /dev/null && "$w/s$p/bas" "$w/$x.s" "$w/s$s/$x" > /dev/null
  done
done
cmp -s "$w/s2/bcc" "$w/s3/bcc" && cmp -s "$w/s2/bas" "$w/s3/bas" || fail "B does not rebuild itself to the same bytes"
cmp -s "$w/s3/bcc" "$here/bin/bcc" && cmp -s "$w/s3/bas" "$here/bin/bas" || fail "bin/ is not what B builds from nothing"
echo "from nothing: stage 0 builds B, B rebuilds itself to the same bytes, and they are bin/"

# ---- 2. the language ----
sh "$here/build.sh" "$here/tests/first.b" "$w/first"
(cd "$here/tests" && { "$w/first" first.in "$w/o" "$w/gone"; echo "exit $?"; } > "$w/got") || true
cmp -s "$w/o" "$here/tests/first.in" || fail "first.b: give/take round trip differs"
[ ! -e "$w/gone" ] || fail "first.b: a file given and dropped is still there"
diff "$here/tests/first.expected" "$w/got" > /dev/null || fail "first.b: not what it must give"
sh "$here/build.sh" "$here/tests/names.b" "$w/names"
"$w/names" > "$w/names.out"
diff "$here/tests/names.expected" "$w/names.out" > /dev/null || fail "names.b"
if "$here/bin/bcc" "$here/tests/names_bad.b" "$w/nb.s" > /dev/null 2>&1; then fail "names_bad.b: a late share was not refused"; fi
echo "the language: every act once as it must be; an act's names are its own; a late share refused"
sh "$here/build.sh" "$here/tests/band.b" "$w/band"
"$w/band" > "$w/band.out"
diff "$here/tests/band.expected" "$w/band.out" > /dev/null || fail "band.b: the structure does not close as it must"
echo "the structure: the band and the twist home at 12, a steady walk back at 12, a walk and its half-lap echo cancel"

# ---- 3. a store of this repository's own texts ----
for p in count send receive ssend sreceive send2 receive2 send3 receive3 send4 receive4 send5 receive5 send6 receive6 \
         send7 receive7 send8 receive8 meet; do
  sh "$here/build.sh" "$here/$p.b" "$w/$p"
done
mkdir -p "$w/store"
n=0
for t in "$here"/*.b "$here"/cc/*.b "$here"/*.md "$here"/bench/*.md; do
  a=$("$w/count" "$t" "$w/a.cnt"); b=$("$w/count" "$t" "$w/b.cnt")
  [ "$a" = "$b" ] && cmp -s "$w/a.cnt" "$w/b.cnt" || fail "counting $t twice differs"
  [ -f "$w/store/$a.cnt" ] && continue
  cp "$w/a.cnt" "$w/store/$a.cnt"; cp "$t" "$w/store/$a.txt"; n=$((n + 1))
done
names=$(cd "$w/store" && ls *.cnt | sed 's/\.cnt$//')
echo "a store of this repository's texts: $n sources, each counted twice to the same bytes and name"

# ---- 4. every reading ----
ok=0
srcs() { for nm in $(echo "$names" | sed -n "$1"); do printf '%s ' "$w/store/$nm.cnt" "$w/store/$nm.txt"; done; }
: > "$w/empty"; "$w/count" "$w/empty" "$w/empty.cnt" > /dev/null
first=$(echo "$names" | head -1); last=$(echo "$names" | tail -1)
awk 'NR % 40 == 7 { print "-- changed --"; next } { print }' "$w/store/$first.txt" > "$w/edited"
head -c 20000 /dev/urandom > "$w/rnd"
for m in "$w/store/$last.txt" "$w/edited" "$w/rnd" "$w/empty"; do
  for held in "$w/empty.cnt $w/empty" "$(srcs 1p)" "$(srcs 1,10p)"; do
    # reading 1: send / receive (one state), ssend / sreceive (several, following)
    one=$(echo "$held" | cut -d' ' -f1)
    "$w/send" "$one" "$m" "$w/o.bm" > /dev/null; "$w/receive" "$one" "$w/o.bm" "$w/o.out" > /dev/null
    cmp -s "$w/o.out" "$m" || fail "reading 1 (send) did not read back $m"
    ok=$((ok + 1))
    "$w/ssend" "$m" "$w/o.bm" $held > /dev/null; "$w/sreceive" "$w/o.bm" "$w/o.out" $held > /dev/null
    cmp -s "$w/o.out" "$m" || fail "reading 1 (ssend) did not read back $m"
    ok=$((ok + 1))
    for r in 2 3 4 5 6 7 8; do
      "$w/send$r" "$m" "$w/o.bm" $held > /dev/null; "$w/receive$r" "$w/o.bm" "$w/o.out" $held > /dev/null
      cmp -s "$w/o.out" "$m" || fail "reading $r did not read back $m"
      ok=$((ok + 1))
    done
  done
done
echo "every reading, 1 to 8: $ok messages carried and read back exactly"

# ---- 5. two B nodes meeting ----
half=$((n / 2)); more=$((half + 3))
mkdir -p "$w/n1" "$w/n2"
for nm in $(echo "$names" | sed -n "1,${more}p"); do cp "$w/store/$nm.cnt" "$w/store/$nm.txt" "$w/n1/"; done
for nm in $(echo "$names" | sed -n "${half},\$p"); do cp "$w/store/$nm.cnt" "$w/store/$nm.txt" "$w/n2/"; done
bad=0123456789abcdef
cp "$w/store/$first.cnt" "$w/n1/$bad.cnt"; cp "$w/store/$first.txt" "$w/n1/$bad.txt"
# a source n1 knows almost entirely: the first text with a line in 40 changed (n1 holds the first text)
ed=$("$w/count" "$w/edited" "$w/ref.cnt"); cp "$w/ref.cnt" "$w/n2/$ed.cnt"; cp "$w/edited" "$w/n2/$ed.txt"
mkdir -p "$w/ref"; cp "$w/store/"* "$w/ref/"; cp "$w/ref.cnt" "$w/ref/$ed.cnt"; cp "$w/edited" "$w/ref/$ed.txt"
port=$((20000 + $$ % 20000))
( "$w/meet" "$w/n1" listen $port 3 > "$w/l.log" 2>&1 ) &
python3 -c 'import time; time.sleep(0.5)'
"$w/meet" "$w/n2" reach 127.0.0.1 $port > "$w/r.log" 2>&1 || true
wait
sa=$(grep -o 'state [0-9a-f]\{16\}' "$w/l.log" | tail -1); sb=$(grep -o 'state [0-9a-f]\{16\}' "$w/r.log" | tail -1)
[ -n "$sa" ] && [ "$sa" = "$sb" ] || { cat "$w/l.log" "$w/r.log"; fail "the two nodes did not reach one state ($sa, $sb)"; }
grep -q "skipping $bad.cnt: its content does not match its name" "$w/l.log" || fail "a source under another name was not skipped"
grep -q "^  took [0-9]* symbols: [0-9]* known" "$w/r.log" || fail "the node did not say what it knew of what it took"
grep -q "holds ${ed%????} as its remainder" "$w/l.log" || { cat "$w/l.log"; fail "a source known almost entirely was not held as its remainder"; }
[ -e "$w/n1/$ed.rm" ] && [ ! -e "$w/n1/$ed.txt" ] && [ ! -e "$w/n1/$ed.cnt" ] || fail "at rest, a source held as remainder kept its text"
[ ! -e "$w/n2/$bad.cnt" ] || fail "a source under another name was given"
rm "$w/n1/$bad.cnt" "$w/n1/$bad.txt"
for d in "$w/n1" "$w/n2"; do
  [ "$(held "$d")" = "$((n + 1))" ] || fail "$d does not hold every source"
  [ -z "$(ls "$d" | grep '\.cnt$')" ] || fail "at rest, $d kept counts its texts give"
  for f in "$d"/*.txt; do nm=$(basename "$f" .txt)
    [ "$nm" = peers ] && continue
    cmp -s "$f" "$w/ref/$nm.txt" || fail "$d/$nm differs from the original"
  done
done
rest=$(cat "$w/n1"/*.txt "$w/n1"/*.rm | wc -c); full=$(cat "$w/ref"/*.cnt "$w/ref"/*.txt | wc -c)
rms=$(ls "$w/n1" "$w/n2" | grep -c '\.rm$' || true)
rmb=$(cat "$w/n1"/*.rm "$w/n2"/*.rm | wc -c)
echo "two B nodes met: one ${sa}, each holding all $((n + 1)) sources, every file its original; a source under another name skipped; $(grep -o 'took [0-9]* symbols: [0-9]* known ([0-9]* per thousand)' "$w/r.log"); $rms held as remainder ($rmb bytes); at rest a store of everything holds $rest bytes, its texts and counts were $full"
# n1 wakes, rebuilding what it holds as remainder, and gives everything to a node holding nothing: every file exact
mkdir -p "$w/n0"
port=$((port + 3))
( "$w/meet" "$w/n1" listen $port 3 > "$w/l.log" 2>&1 ) &
python3 -c 'import time, sys
for i in range(200):
    if "listening" in open(sys.argv[1]).read(): break
    time.sleep(0.05)' "$w/l.log"
"$w/meet" "$w/n0" reach 127.0.0.1 $port > "$w/r.log" 2>&1 || true
wait
s0=$(grep -o 'state [0-9a-f]\{16\}' "$w/r.log" | tail -1)
[ "$s0" = "$sa" ] || { cat "$w/l.log" "$w/r.log"; fail "woken from its remainders, the node is not in the same state"; }
[ "$(held "$w/n0")" = "$((n + 1))" ] || fail "the woken node did not give every source"
"$w/meet" "$w/n0" wake > /dev/null
for f in "$w/ref"/*.cnt; do nm=$(basename "$f" .cnt)
  cmp -s "$f" "$w/n0/$nm.cnt" && cmp -s "$w/n0/$nm.txt" "$w/ref/$nm.txt" || fail "$nm, rebuilt from what was held, differs"
done
[ -e "$w/n1/$ed.rm" ] && [ ! -e "$w/n1/$ed.txt" ] || fail "the woken node did not rest again"
echo "a node woken from its texts and remainders: the same ${s0}, every source given exactly (text and counts), at rest again"
# asking: a query joined from a line of know.b and a line of band.b stands as those two parts, each where it is, and what
# follows is band.b's text after its line; words held nowhere stand nowhere
kn=$("$w/count" "$here/know.b" "$w/kn.cnt"); kl=$(grep -n '^act know_put {' "$here/know.b" | cut -d: -f1)
bn=$("$w/count" "$here/band.b" "$w/bn.cnt"); bl=$(grep -n '^act bhome {' "$here/band.b" | cut -d: -f1)
printf 'act know_put {act bhome {' > "$w/q"
"$w/meet" "$w/n1" ask "$w/q" > "$w/a.log"
grep -q "; 0 stand nowhere" "$w/a.log" && grep -q "\"act know_put {\"  14 symbols, in ${kn%????} at line $kl\$" "$w/a.log" \
  && grep -q "\"act bhome {\"  11 symbols, in ${bn%????} at line $bl\$" "$w/a.log" || { cat "$w/a.log"; fail "a query of two held lines did not stand as them"; }
sed -n "${bl},$((bl + 1))p" "$here/band.b" | cut -c12- | head -1 > "$w/want"; sed -n "$((bl + 1))p" "$here/band.b" >> "$w/want"
sed -n '/what follows, from/,$p' "$w/a.log" | sed -n 2,3p > "$w/got"
cmp -s "$w/want" "$w/got" || { cat "$w/a.log"; fail "what follows is not the held text after where the query ends"; }
# a query ending where band.b ends: what follows passes elsewhere, each symbol from a held text, the stretch from where
# it begins there verbatim in that text
tail -c 60 "$here/band.b" > "$w/q"
"$w/meet" "$w/n1" ask "$w/q" > "$w/a.log"
from=$(sed -n 's/^  what follows, from \([0-9a-f]\{12\}\) at line \([0-9]*\).*/\1 \2/p' "$w/a.log")
[ -n "$from" ] && [ "${from%% *}" != "${bn%????}" ] || { cat "$w/a.log"; fail "what follows the end of a held text did not pass elsewhere"; }
python3 - "$w/a.log" "$w/ref" ${from%% *} <<'PY' || { cat "$w/a.log"; fail "what follows is not held text"; }
import sys, glob
log = open(sys.argv[1], 'rb').read()
i = log.index(b'what follows, from '); i = log.index(b'\n', i) + 1
j = log.find(b'\n  after ', i)
ans = log[i:j if j >= 0 else len(log)].rstrip(b'\n')
src = open(glob.glob(sys.argv[2] + '/' + sys.argv[3] + '*.txt')[0], 'rb').read()
sys.exit(0 if len(ans) > 50 and ans in src else 1)
PY
printf 'zebra quantum violin' > "$w/q"
"$w/meet" "$w/n1" ask "$w/q" > "$w/a.log"; grep -q "0 stand in what this node holds" "$w/a.log" || fail "words held nowhere stood somewhere"
[ -z "$(ls "$w/n1" | grep '\.cnt$' | grep -v "$bad")" ] || { ls "$w/n1" | grep "\.cnt$"; fail "asked, the node did not rest"; }
echo "asking a node: a query of two held lines stands as those lines (know.b $kl, band.b $bl), what follows is band.b's own text; past band.b's end it passes to the held text that agrees longest; words held nowhere stand nowhere"

# ---- 6. one node listening, several arriving ----
third=$((n / 3)); two=$((2 * third))
mkdir -p "$w/m1" "$w/m2" "$w/m3"
for nm in $(echo "$names" | sed -n "1,${third}p"); do cp "$w/store/$nm.cnt" "$w/store/$nm.txt" "$w/m1/"; done
for nm in $(echo "$names" | sed -n "${third},${two}p"); do cp "$w/store/$nm.cnt" "$w/store/$nm.txt" "$w/m2/"; done
for nm in $(echo "$names" | sed -n "${two},\$p"); do cp "$w/store/$nm.cnt" "$w/store/$nm.txt" "$w/m3/"; done
port=$((port + 1))
( "$w/meet" "$w/m1" listen $port 3 > "$w/l.log" 2>&1 ) &
python3 -c 'import time; time.sleep(0.5)'
for d in m2 m3 m2 m3; do "$w/meet" "$w/$d" reach 127.0.0.1 $port > /dev/null 2>&1 || true; done
wait
[ "$(grep -c 'met @' "$w/l.log")" = 4 ] || { cat "$w/l.log"; fail "the listener did not meet all four arrivals"; }
grep -q 'the meeting changed nothing: stops listening' "$w/l.log" || fail "the listener did not stop when nothing changed"
for d in m1 m2 m3; do [ "$(held "$w/$d")" = "$n" ] || fail "$d does not hold every source"; done
echo "one node listening met four arrivals in turn, stopped when a meeting changed nothing; every store holds all $n"

# ---- 7. three nodes closing through whom they know ----
mkdir -p "$w/kx" "$w/ky" "$w/kz"
for nm in $(echo "$names" | sed -n "1,${third}p"); do cp "$w/store/$nm.cnt" "$w/store/$nm.txt" "$w/ky/"; done
for nm in $(echo "$names" | sed -n "${third},${two}p"); do cp "$w/store/$nm.cnt" "$w/store/$nm.txt" "$w/kx/"; done
for nm in $(echo "$names" | sed -n "${two},\$p"); do cp "$w/store/$nm.cnt" "$w/store/$nm.txt" "$w/kz/"; done
py=$((port + 1)); pz=$((port + 2))
for pair in "ky $py" "kz $pz"; do
  set -- $pair
  ( "$w/meet" "$w/$1" listen $2 2 127.0.0.1:$2 > /dev/null 2>&1 ) &
  python3 -c 'import time; time.sleep(0.5)'
  "$w/meet" "$w/kx" reach 127.0.0.1 $2 > /dev/null 2>&1 || true
  wait
done
( "$w/meet" "$w/ky" listen $py 4 127.0.0.1:$py > /dev/null 2>&1 ) &
( "$w/meet" "$w/kz" listen $pz 4 127.0.0.1:$pz > /dev/null 2>&1 ) &
python3 -c 'import time; time.sleep(0.5)'
"$w/meet" "$w/kx" known > "$w/k.log" 2>&1 || true
wait
grep -q 'a round changed nothing: what it knows has closed' "$w/k.log" || { cat "$w/k.log"; fail "meeting those it knows did not close"; }
for d in kx ky kz; do [ "$(held "$w/$d")" = "$n" ] || fail "$d does not hold every source"; done
echo "three nodes closed through whom they know: $(grep -o '([0-9]* rounds)' "$w/k.log"), every store holds all $n"
