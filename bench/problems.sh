#!/bin/sh
# problems.sh TEXT STORE C-B: B on its own problems, against what established tools (written in C) reach on the
# same problem, each solving it its own way. Every result must come back exactly (each tool's own round trip), or it
# does not count. Writes PROBLEMS.md beside this script.
#   1. carrying a text: only the remainder travels (B: send, against nothing held) / gzip -9, bzip2 -9, xz -9e, zstd -19
#   2. carrying a text against what both hold (B: ssend, against a state of sources with their texts) / zstd -19
#      --patch-from (told which file to read against), and xz, zstd: what (state + text) costs more than the state alone
#   3. two holders becoming one state (B: a meeting, bytes on the wire both ways) / rsync -az, both ways
#   4. counting a source (B: count) / the C kernel (b count)
set -e
here=$(cd "$(dirname "$0")" && pwd)
text=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
store=$(cd "$2" && pwd)
cb=$(cd "$(dirname "$3")" && pwd)/$(basename "$3")
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
B="$here/../build.sh"
for p in send receive ssend sreceive send7 receive7 count meet; do sh "$B" "$here/../$p.b" "$w/$p"; done
sz() { stat -c %s "$1"; }
bps() { echo "$1 $2" | awk '{printf "%.3f", 8 * $1 / $2}'; }           # bits per symbol

# ---- the texts ----
tail -c +20000001 "$text" | head -c 2000000 > "$w/english"            # 2 MB of a dictionary, as written
cat "$here"/../*.b "$here"/../cc/*.b "$store"/../src/*.c "$store"/../src/*.h 2>/dev/null > "$w/code"
cat "$store"/*.txt > "$w/store"
head -c 1000000 /usr/share/dict/words > "$w/words"
: > "$w/empty"; "$w/count" "$w/empty" "$w/empty.cnt" > /dev/null

{
echo "# B on its own problems"
echo
echo "Each problem is solved by B in its own way and by established tools (written in C) in theirs; every result came"
echo "back exactly (each tool's own round trip). Sizes in bytes; bits per symbol (bps) = 8 x bytes / symbols; times in"
echo "seconds (one run). Machine: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ //')."
echo
echo "## 1. Carrying a text: only the remainder travels"
echo
echo "B reads the text against nothing held (\`send\`, growing as it reads, following what it has read). B 1 is reading 1"
echo "(SPEC 4: follows after 12 symbols, what C nodes read); B 7 is reading 7 (\`send7\`, what two B nodes read: SPEC-reading2 to"
echo "SPEC-reading7)."
echo
echo "| text | symbols | B 1 | B 7 | gzip -9 | bzip2 -9 | xz -9e | zstd -19 | B 7 time (there / back) | xz time (there / back) |"
echo "|---|---|---|---|---|---|---|---|---|---|"
} > "$w/out"

for t in english code store words; do
  n=$(sz "$w/$t")
  "$w/send" "$w/empty.cnt" "$w/$t" "$w/$t.bm" > /dev/null
  "$w/receive" "$w/empty.cnt" "$w/$t.bm" "$w/$t.back" > /dev/null
  cmp -s "$w/$t" "$w/$t.back" || { echo "B did not read $t back"; exit 1; }
  /usr/bin/time -f %e -o "$w/t" "$w/send7" "$w/$t" "$w/$t.bm2" "$w/empty.cnt" "$w/empty" > /dev/null; bt=$(cat "$w/t")
  /usr/bin/time -f %e -o "$w/t" "$w/receive7" "$w/$t.bm2" "$w/$t.back2" "$w/empty.cnt" "$w/empty" > /dev/null; br=$(cat "$w/t")
  cmp -s "$w/$t" "$w/$t.back2" || { echo "B (reading 7) did not read $t back"; exit 1; }
  row="| $t | $n | $(sz "$w/$t.bm") ($(bps $(sz "$w/$t.bm") $n)) | **$(sz "$w/$t.bm2")** ($(bps $(sz "$w/$t.bm2") $n))"
  for c in "gzip -9" "bzip2 -9" "xz -9e" "zstd -19 -q"; do
    $c -c "$w/$t" > "$w/$t.z"
    d=$(echo "$c" | cut -d' ' -f1)
    $d -d -c < "$w/$t.z" > "$w/$t.zb" 2>/dev/null; cmp -s "$w/$t" "$w/$t.zb" || { echo "$c did not read $t back"; exit 1; }
    row="$row | $(sz "$w/$t.z") ($(bps $(sz "$w/$t.z") $n))"
  done
  /usr/bin/time -f %e -o "$w/t" xz -9e -c "$w/$t" > "$w/$t.xz"; xt=$(cat "$w/t")
  /usr/bin/time -f %e -o "$w/t" xz -d -c "$w/$t.xz" > /dev/null; xr=$(cat "$w/t")
  echo "$row | $bt / $br | $xt / $xr |" >> "$w/out"
done

# ---- 2. against what both hold ----
head -c 5000000 "$text" > "$w/held"                                    # the state: 5 MB of the dictionary
"$w/count" "$w/held" "$w/held.cnt" > /dev/null
tail -c +4000001 "$text" | head -c 2000000 > "$w/half"                 # half of it stands in what is held
tail -c +20000001 "$text" | head -c 2000000 > "$w/apart"               # none of it does
awk 'NR % 40 == 7 { print "-- changed --"; next } { print }' "$w/code" > "$w/code.edited"
"$w/count" "$w/code" "$w/code.cnt" > /dev/null
{
echo
echo "## 2. Carrying a text against what both already hold"
echo
echo "B reads the text against a state of sources it holds with their texts (\`ssend\`): it finds by itself where the"
echo "text stands in them and follows. zstd is told which file to read against (\`--patch-from\`); for xz and zstd -19"
echo "\`--long\`, the cost of the text given the state is what (state + text) costs more than the state alone."
echo
echo "| text | held | symbols | B 1 | B 7 | zstd --patch-from | xz -9e: (held + text) - held | zstd --long: (held + text) - held |"
echo "|---|---|---|---|---|---|---|---|"
} >> "$w/out"
for c in "half:held:2 MB, half in what is held" "apart:held:2 MB, none in what is held" "code.edited:code:the code, a line changed every 40"; do
  m=${c%%:*}; r=$(echo "$c" | cut -d: -f2); label=$(echo "$c" | cut -d: -f3)
  n=$(sz "$w/$m")
  "$w/ssend" "$w/$m" "$w/$m.sbm" "$w/$r.cnt" "$w/$r" > /dev/null
  "$w/sreceive" "$w/$m.sbm" "$w/$m.sback" "$w/$r.cnt" "$w/$r" > /dev/null
  cmp -s "$w/$m" "$w/$m.sback" || { echo "B did not read $m back"; exit 1; }
  "$w/send7" "$w/$m" "$w/$m.sbm2" "$w/$r.cnt" "$w/$r" > /dev/null
  "$w/receive7" "$w/$m.sbm2" "$w/$m.sback2" "$w/$r.cnt" "$w/$r" > /dev/null
  cmp -s "$w/$m" "$w/$m.sback2" || { echo "B (reading 7) did not read $m back"; exit 1; }
  zstd -19 -q --long=27 --patch-from="$w/$r" -c "$w/$m" > "$w/$m.zp"
  zstd -d -q --long=27 --patch-from="$w/$r" -c "$w/$m.zp" > "$w/$m.zpb"; cmp -s "$w/$m" "$w/$m.zpb" || { echo "zstd patch failed"; exit 1; }
  cat "$w/$r" "$w/$m" > "$w/both"
  xa=$(xz -9e -c "$w/$r" | wc -c); xb=$(xz -9e -c "$w/both" | wc -c)
  za=$(zstd -19 -q --long=27 -c "$w/$r" | wc -c); zb=$(zstd -19 -q --long=27 -c "$w/both" | wc -c)
  echo "| $label | $r | $n | $(sz "$w/$m.sbm") ($(bps $(sz "$w/$m.sbm") $n)) | **$(sz "$w/$m.sbm2")** ($(bps $(sz "$w/$m.sbm2") $n)) | $(sz "$w/$m.zp") ($(bps $(sz "$w/$m.zp") $n)) | $((xb - xa)) ($(bps $((xb - xa)) $n)) | $((zb - za)) ($(bps $((zb - za)) $n)) |" >> "$w/out"
done

# ---- 3. a meeting against rsync ----
names=$(cd "$store" && ls *.cnt | sed 's/\.cnt$//')
fill() { rm -rf "$1"; mkdir -p "$1"; for nm in $(echo "$names" | sed -n "$2"); do cp "$store/$nm.cnt" "$store/$nm.txt" "$1/"; done; }
meet() {      # dirA dirB -> bytes on the wire, both ways
  ( "$w/meet" "$1" listen 7901 10 > "$w/l.log" 2>&1 ) &
  python3 -c 'import time; time.sleep(0.5)'
  "$w/meet" "$2" reach 127.0.0.1 7901 > "$w/r.log" 2>&1
  wait
  a=$(grep -o '[0-9]* bytes from me' "$w/l.log" | cut -d' ' -f1); b=$(grep -o '[0-9]* bytes from me' "$w/r.log" | cut -d' ' -f1)
  echo $((a + b))
}
rs() {        # dirA dirB -> bytes rsync moves to make each hold what the other holds (both ways)
  x=$(rsync -az --stats "$1/" "$2/" | awk '/Total bytes sent:/ {gsub(",", "", $4); s=$4} /Total bytes received:/ {gsub(",", "", $4); r=$4} END {print s + r}')
  y=$(rsync -az --stats "$2/" "$1/" | awk '/Total bytes sent:/ {gsub(",", "", $4); s=$4} /Total bytes received:/ {gsub(",", "", $4); r=$4} END {print s + r}')
  echo $((x + y))
}
same() { [ "$("$cb" store state "$1" | cut -d' ' -f2)" = "$("$cb" store state "$2" | cut -d' ' -f2)" ]; }
{
echo
echo "## 3. Two holders becoming one state"
echo
echo "Two stores; afterwards each must hold what both held. B: one meeting (greeting, proof, and every source the other"
echo "lacks as remainder against what both hold), the bytes each side wrote, greeting and proof included; two B nodes"
echo "read the exchange with reading 7. rsync -az, run both ways: the bytes it sent and received. B never sends counts"
echo "(the receiver counts the text and checks it gives the name), so the fair rsync moves only the texts."
echo
echo "| the two stores | B meeting | rsync -az, texts only | rsync -az, texts and counts |"
echo "|---|---|---|---|"
} >> "$w/out"
fill "$w/m1" 1,30p; fill "$w/m2" 25,68p
bm=$(meet "$w/m1" "$w/m2"); same "$w/m1" "$w/m2" || { echo "the meeting did not reach one state"; exit 1; }
fill "$w/r1" 1,30p; fill "$w/r2" 25,68p
rb=$(rs "$w/r1" "$w/r2"); same "$w/r1" "$w/r2" || { echo "rsync did not reach one state"; exit 1; }
texts() { rm -rf "$1.t"; mkdir -p "$1.t"; cp "$1"/*.txt "$1.t/"; }
fill "$w/t1" 1,30p; fill "$w/t2" 25,68p; texts "$w/t1"; texts "$w/t2"
rt=$(rs "$w/t1.t" "$w/t2.t")
echo "| 30 and 44 of the store's 68 sources, 6 in common | **$bm** | $rt | $rb |" >> "$w/out"
# one holds sources, the other the same sources and an edited copy of each (new sources: new names)
fill "$w/e1" 1,20p; fill "$w/e2" 1,20p
for nm in $(echo "$names" | sed -n 1,20p); do
  awk 'NR % 40 == 7 { print "-- changed --"; next } { print }' "$store/$nm.txt" > "$w/ed.txt"
  e=$("$w/count" "$w/ed.txt" "$w/ed.cnt"); cp "$w/ed.cnt" "$w/e2/$e.cnt"; cp "$w/ed.txt" "$w/e2/$e.txt"
done
rm -rf "$w/f1" "$w/f2"; cp -r "$w/e1" "$w/f1"; cp -r "$w/e2" "$w/f2"
texts "$w/e1"; texts "$w/e2"; rt=$(rs "$w/e1.t" "$w/e2.t")
bm=$(meet "$w/e1" "$w/e2"); same "$w/e1" "$w/e2" || { echo "the meeting did not reach one state"; exit 1; }
rb=$(rs "$w/f1" "$w/f2"); same "$w/f1" "$w/f2" || { echo "rsync did not reach one state"; exit 1; }
echo "| 20 sources / the same 20 and an edited copy of each (new names) | **$bm** | $rt | $rb |" >> "$w/out"

# ---- 4. counting ----
{
echo
echo "## 4. Counting a source"
echo
echo "| text | symbols | B count | C kernel (b count) | the same .cnt |"
echo "|---|---|---|---|---|"
} >> "$w/out"
for t in english held; do
  /usr/bin/time -f %e -o "$w/t" "$w/count" "$w/$t" "$w/$t.b.cnt" > /dev/null; bt=$(cat "$w/t")
  /usr/bin/time -f %e -o "$w/t" "$cb" count "$w/$t" "$w/$t.c.cnt" > /dev/null; ct=$(cat "$w/t")
  cmp -s "$w/$t.b.cnt" "$w/$t.c.cnt" && s=yes || s=NO
  echo "| $t | $(sz "$w/$t") | **$bt** | $ct | $s |" >> "$w/out"
done
[ -f "$here/PROBLEMS-reading.md" ] && { echo; cat "$here/PROBLEMS-reading.md"; } >> "$w/out"
python3 "$here/boldmin.py" "$w/out"                             # the smallest of each row, whoever it is
cp "$w/out" "$here/PROBLEMS.md"
cat "$here/PROBLEMS.md"
