# The reader's corpus

Frozen: these files do not change, so that every measurement of the reader is against the same texts.

| file | what | from |
|---|---|---|
| english.txt | 500,000 bytes of a dictionary, as written | Webster's 1913 (public domain), from byte 20,000,000 |
| code.txt | the B and C sources of B, once | `bx/*.b`, `bx/cc/*.b`, `src/*.c`, `src/*.h`, as they were when frozen |
| store.txt | every text in the store, joined | `B-store/*.txt` |
| words.txt | 500,000 bytes of a sorted word list | `/usr/share/dict/words` |
| held.txt | 1,000,000 bytes of the dictionary: a state to read against | Webster's 1913, from the start |
| half.txt | 500,000 bytes, its first half inside held.txt | Webster's 1913, from byte 750,000 |
| code-edited.txt | code.txt with a line changed every 40 lines | |
| empty.txt | nothing: the empty state | |
