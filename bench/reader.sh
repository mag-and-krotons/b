#!/bin/sh
# reader.sh [--record]: the reader on the frozen corpus (bench/corpus): bytes and time, readings 1 to 8, both ways,
# every round trip checked; compared with the recorded baseline (bench/reader-baseline.txt), or recorded as it.
# Reading 1 is ssend/sreceive (what C nodes read); reading 2 is send2/receive2; reading 3 send3/receive3;
# reading 4 send4/receive4; reading 5 send5/receive5; reading 6 send6/receive6; reading 7 send7/receive7; reading 8 send8/receive8. Time: the
# best of two runs.
set -e
here=$(cd "$(dirname "$0")" && pwd)
c="$here/corpus"
(cd "$c" && sha256sum -c --quiet SHA256SUMS) || { echo "the corpus has changed: it must not"; exit 1; }
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
for p in ssend sreceive send2 receive2 send3 receive3 send4 receive4 send5 receive5 send6 receive6 send7 receive7 send8 receive8 count; do sh "$here/../build.sh" "$here/../$p.b" "$w/$p"; done
for s in empty held code; do "$w/count" "$c/$s.txt" "$w/$s.cnt" > /dev/null; done
best() {      # program args... -> the best of two times
  b=999999
  for i in 1 2; do /usr/bin/time -f %e -o "$w/t" "$@" > /dev/null; b=$(echo "$(cat "$w/t") $b" | awk '{print ($1 < $2) ? $1 : $2}'); done
  echo "$b"
}
: > "$w/now"
for case in english:empty code:empty store:empty words:empty half:held code-edited:code; do
  m=${case%%:*}; s=${case#*:}
  n=$(stat -c %s "$c/$m.txt")
  for r in 1 2 3 4 5 6 7 8; do
    case $r in 1) snd="$w/ssend"; rcv="$w/sreceive";; 2) snd="$w/send2"; rcv="$w/receive2";; 3) snd="$w/send3"; rcv="$w/receive3";; 4) snd="$w/send4"; rcv="$w/receive4";; 5) snd="$w/send5"; rcv="$w/receive5";; 6) snd="$w/send6"; rcv="$w/receive6";; 7) snd="$w/send7"; rcv="$w/receive7";; 8) snd="$w/send8"; rcv="$w/receive8";; esac
    t1=$(best "$snd" "$c/$m.txt" "$w/$m.$r.bm" "$w/$s.cnt" "$c/$s.txt")
    t2=$(best "$rcv" "$w/$m.$r.bm" "$w/$m.$r.back" "$w/$s.cnt" "$c/$s.txt")
    cmp -s "$c/$m.txt" "$w/$m.$r.back" || { echo "reading $r did not read $m back"; exit 1; }
    echo "$m $r $n $(stat -c %s "$w/$m.$r.bm") $t1 $t2" >> "$w/now"
  done
done
if [ "$1" = --record ]; then cp "$w/now" "$here/reader-baseline.txt"; echo "recorded as the baseline:"; fi
base="$here/reader-baseline.txt"
awk -v B="$base" '
  BEGIN { while ((getline l < B) > 0) { split(l, f, " "); bb[f[1] " " f[2]] = f[4]; bt[f[1] " " f[2]] = f[5] + f[6] } }
  { k = $1 " " $2; tot[$2] += $5 + $6; sym[$2] += $3; bits = 8 * $4 / $3
    d = ""; if (k in bb) { db = 100 * ($4 / bb[k] - 1); dt = 100 * (($5 + $6) / bt[k] - 1); d = sprintf("  bytes %+.2f %%  time %+.0f %%", db, dt) }
    printf "reading %s  %-12s %8d symbols  %8d bytes  %.3f bps  %6.2f s there  %6.2f s back%s\n", $2, $1, $3, $4, bits, $5, $6, d }
  END { for (r = 1; r <= 8; r++) printf "reading %d: %.2f microseconds a symbol, there and back\n", r, 1e6 * tot[r] / (2 * sym[r]) }' "$w/now"
