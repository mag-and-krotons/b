#!/bin/sh
# run.sh: the language's own test (tests/first.b, every act once), then the count kernel against the store and C.
# Usage (from bx/): sh tests/run.sh [STORE] [C-B]
set -e
here=$(cd "$(dirname "$0")/.." && pwd); work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
sh "$here/build.sh" "$here/tests/first.b" "$work/first"
(cd "$here/tests" && { "$work/first" first.in "$work/o"; echo "exit $?"; } > "$work/got") || true
cmp -s "$work/o" "$here/tests/first.in" || { echo "first.b: give/take round trip differs"; exit 1; }
diff "$here/tests/first.expected" "$work/got" && echo "first.b: ok"
sh "$here/build.sh" "$here/tests/names.b" "$work/names"
"$work/names" > "$work/names.out"
diff "$here/tests/names.expected" "$work/names.out" && echo "names.b: an act's names are its own"
if "$here/bin/bcc" "$here/tests/names_bad.b" "$work/nb.s" > /dev/null 2>&1; then echo "names_bad.b: a late share was not refused"; exit 1; fi
echo "names_bad.b: a name shared after it was used as the act's own is refused"
sh "$here/tests/count_test.sh" "${1:-$here/../B-store}" "${2:-$here/../b/b}"
sh "$here/tests/model_test.sh" "${1:-$here/../B-store}" "${2:-$here/../b/b}"
sh "$here/tests/store_test.sh" "${1:-$here/../B-store}" "${2:-$here/../b/b}"
sh "$here/tests/meet_test.sh" "${1:-$here/../B-store}" "${2:-$here/../b/b}"
# B builds B: the compiler and the assembler, built by themselves, are the same bytes
w=$(mktemp -d)
"$here/bin/bcc" "$here/bcc.b" "$w/bcc.s" && "$here/bin/bas" "$w/bcc.s" "$w/bcc"
"$here/bin/bcc" "$here/bas.b" "$w/bas.s" && "$here/bin/bas" "$w/bas.s" "$w/bas"
if cmp -s "$w/bcc" "$here/bin/bcc" && cmp -s "$w/bas" "$here/bin/bas"; then echo "B builds B: bcc and bas rebuild themselves to the same bytes"; else echo "B builds B: DIFFERS"; rm -rf "$w"; exit 1; fi
rm -rf "$w"
