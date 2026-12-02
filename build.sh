#!/bin/sh
# build.sh PROGRAM.b PROGRAM: B, built by B (bin/bcc, then bin/bas). The first time, with no bin/ yet, bcc.py and
# bas.py build bin/bcc and bin/bas from bcc.b and bas.b; after that nothing but B builds B.
set -e
here=$(cd "$(dirname "$0")" && pwd)
if [ ! -x "$here/bin/bcc" ] || [ ! -x "$here/bin/bas" ]; then
  mkdir -p "$here/bin"
  python3 "$here/bcc.py" "$here/bcc.b" -o "$here/bin/bcc"
  python3 "$here/bcc.py" "$here/bas.b" -o "$here/bin/bas"
fi
s=$(mktemp); trap 'rm -f "$s"' EXIT
"$here/bin/bcc" "$1" "$s"
"$here/bin/bas" "$s" "$2"
