#!/bin/sh
# run.sh [STORE C-B]: B checked by itself (tests/self.sh: from nothing, the language, every reading, two B nodes
# meeting), then, given a store and the C kernel's b (BeTeR-Kernel, b/), B against C to the byte: the count kernel,
# the model, the reader against several sources, and nodes of either meeting.
# Usage (from the repository): sh tests/run.sh, or sh tests/run.sh STORE C-B
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
sh "$here/tests/self.sh"
if [ $# -lt 2 ]; then
  echo "against C: not run (give a store and the C kernel's b: sh tests/run.sh STORE C-B)"
  exit 0
fi
sh "$here/tests/count_test.sh" "$1" "$2"
sh "$here/tests/model_test.sh" "$1" "$2"
sh "$here/tests/store_test.sh" "$1" "$2"
sh "$here/tests/meet_test.sh" "$1" "$2"
