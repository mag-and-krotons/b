#!/bin/sh
# run.sh STORE C-B: B against C, to the byte: the count kernel, the model, the reader against several sources, and
# nodes of either meeting. C's world (its kernel, its store) is outside B, so this comparison is the one check kept in
# the shell. B checks itself by itself: bin/b tests/self.b self && ./self
# Usage (from the repository): sh tests/run.sh STORE C-B
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
sh "$here/tests/count_test.sh" "$1" "$2"
sh "$here/tests/model_test.sh" "$1" "$2"
sh "$here/tests/store_test.sh" "$1" "$2"
sh "$here/tests/meet_test.sh" "$1" "$2"
