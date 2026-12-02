#!/bin/sh
# run.sh TEXTFILE [RUNS]: B against gcc on eight kinds of work, each written the same way in both (NAME.b, NAME.c).
# B is built by B (../build.sh: bin/bcc, bin/bas); C by gcc -O2, -O3, and -O3 -march=native. Every build must print
# the same result, or its time does not count. Times are the best of RUNS (default 3), runs alternating; memory is
# the peak resident size. Writes RESULTS.md beside this script.
set -e
here=$(cd "$(dirname "$0")" && pwd)
text=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
runs=${2:-3}
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
# a bigger text for the byte-at-a-time scan: the text eight times over
for i in 1 2 3 4 5 6 7 8; do cat "$text"; done > "$work/text8"

# name | argument | what it stresses
cat > "$work/plan" <<EOF
sieve|200000000|streaming stores, a branch per number
hash|10000000|random memory: open addressing, 2^24 slots
heap|5000000|compares and swaps in a loop (heapsort)
quick|20000000|recursion: an act that does itself (quicksort)
matmul|1500|32-bit multiply-adds (what vectorizing compilers do best)
fib|40|nothing but calls
sha|$work/text8|64-bit rotations and adds in a long dependent chain (SHA-512)
scan|$work/text8|a byte at a time with branches (lines, words, a hash)
EOF

echo "building ..."
while IFS='|' read -r n a what; do
  sh "$here/../build.sh" "$here/$n.b" "$work/$n.B"
  gcc -O2 -o "$work/$n.O2" "$here/$n.c"
  gcc -O3 -o "$work/$n.O3" "$here/$n.c"
  gcc -O3 -march=native -o "$work/$n.N" "$here/$n.c"
done < "$work/plan"

best() {      # program argument -> "seconds kilobytes" (the best time of $runs, the peak memory)
  bt=999999; mem=0
  for r in $(seq "$runs"); do
    /usr/bin/time -f "%e %M" -o "$work/t" "$1" "$2" > "$work/out" 2>/dev/null
    t=$(cut -d' ' -f1 "$work/t"); m=$(cut -d' ' -f2 "$work/t")
    bt=$(echo "$t $bt" | awk '{print ($1 < $2) ? $1 : $2}'); mem=$m
  done
  echo "$bt $mem"
}

{
echo "# B against gcc"
echo
echo "Each workload is written the same way in B and in C (\`bench/NAME.b\`, \`bench/NAME.c\`). B is built by B; C by"
echo "gcc $(gcc -dumpversion). Time: the best of $runs runs, in seconds. Memory: peak resident size, MB. Ratio: gcc's time"
echo "divided by B's (above 1: B is faster). Machine: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | sed 's/^ //')."
echo
echo "| work | stresses | B | gcc -O2 | gcc -O3 | gcc -O3 native | B vs -O2 | B vs fastest gcc | memory B / C | same result |"
echo "|---|---|---|---|---|---|---|---|---|---|"
} > "$work/results"

while IFS='|' read -r n a what; do
  echo "running $n ..." >&2
  set -- $(best "$work/$n.B" "$a"); tb=$1; mb=$2; cp "$work/out" "$work/out.B"
  set -- $(best "$work/$n.O2" "$a"); t2=$1; m2=$2; cp "$work/out" "$work/out.O2"
  set -- $(best "$work/$n.O3" "$a"); t3=$1; cp "$work/out" "$work/out.O3"
  set -- $(best "$work/$n.N" "$a"); tn=$1; cp "$work/out" "$work/out.N"
  same=yes
  for k in O2 O3 N; do cmp -s "$work/out.B" "$work/out.$k" || same=NO; done
  fastest=$(echo "$t2 $t3 $tn" | awk '{m=$1; if ($2<m) m=$2; if ($3<m) m=$3; print m}')
  r2=$(echo "$t2 $tb" | awk '{printf "%.2f", ($2 > 0) ? $1 / $2 : 0}')
  rf=$(echo "$fastest $tb" | awk '{printf "%.2f", ($2 > 0) ? $1 / $2 : 0}')
  mm=$(echo "$mb $m2" | awk '{printf "%.0f / %.0f", $1 / 1024, $2 / 1024}')
  label=$n; [ "$n" = sha ] && label="sha (224 MB)"; [ "$n" = scan ] && label="scan (224 MB)"
  echo "| $label | $what | $tb | $t2 | $t3 | $tn | $r2 | $rf | $mm | $same |" >> "$work/results"
done < "$work/plan"

cp "$work/results" "$here/RESULTS.md"
cat "$here/RESULTS.md"
