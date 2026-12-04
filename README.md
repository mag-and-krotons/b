# B, compiled straight to x86-64

Four layers, each built on the one before, with no C compiler, assembler, linker or C library anywhere in what runs:

| layer | file | what it is |
|---|---|---|
| the language | `b.b` (with `cc/`), built by itself into `bin/b`; `bcc.py` started it | B: wholes, positions, walks that only add, closing, the remainder, acts with names of their own; files, directories and other programs run. Compiles to the B assembly. |
| the assembly | `as/`, in `bin/b` with the language; `bas.py` started it | the same acts one level down (`WALK` is a walk's step; `DIVREM` gives the remainder), assembled byte by byte into a static ELF executable that talks to Linux only through `SYS`. |
| the kernel | `count.b` | SPEC section 2 (the counts, the `.cnt` file and the source's name), in B. |
| the model | `reader.b`, `coder.b`; `send.b`, `receive.b`, `ssend.b`, `sreceive.b` | SPEC sections 4, 4.1, 4.2 and 5: a reader with its own state, moved by every symbol it reads, and only the remainder carried forward. |
| the node | `meet.b` (with `counts.b`, `sha512.b`, `ed25519.b`) | SPEC section 7: two nodes meet, prove who they are, give each other what the other lacks as remainder against what both hold, and leave in the same state. Meets C nodes and B nodes alike. |

    bin/b count.b count                             # B -> B assembly -> machine code, in one B program
    bin/b bcc.b bcc && ./bcc count.b count.s        # the B assembly itself, to read (bas.b assembles it alone)
    ./count text.txt text.cnt                       # prints the source's name
    ./send state.cnt message out.bm [still]         # only the remainder travels
    ./receive state.cnt out.bm message [still]      # refuses a message read against another state
    ./ssend message out.bm A.cnt A.txt B.cnt B.txt ...   # against several sources, following their texts
    ./sreceive out.bm message A.cnt A.txt ...            #   (as b store send / b store receive)
    ./bmeet STORE listen PORT SECONDS [HOST:PORT]   # a node: wait for one other to arrive
    ./bmeet STORE reach A.B.C.D PORT                #   or reach one
    ./bmeet STORE known                             #   or meet everyone it knows, until a round changes nothing
    ./bmeet STORE wake                              #   or only make its counts and remainders' texts, for other readers
    ./bmeet STORE ask QUERY                         #   or say where the text in QUERY stands in what it holds
    bin/b cb.b cb && ./cb cb FILE.c ... -o PROGRAM  # C built by B: C files into a program (cb, below)
    bin/b tests/self.b self && ./self               # B checked by itself: nothing but bin/b and this repository
    sh tests/run.sh STORE C_B                       # B against C's kernel and store (C's world, so in the shell)

B builds B: `bin/b` is `b.b`, the compiler (`cc/`) and the assembler (`as/`) in one program, the assembly passed in
memory, built by itself. `bcc.b` and `bas.b` are the same parts as two programs, to see the assembly. `bcc.py` built
B once and is kept to start it again from nothing (`python3 bcc.py b.b -o bin/b`); nothing else uses it.

B stands alone: it builds itself, runs its programs (`run`, `start`, `wait`), makes and drops files and directories
(`give`, `drop`, `dir`), waits (`pause`), and checks itself (`tests/self.b`): B rebuilt to the same bytes, the
language, the structure, a store of the repository's texts, every reading, and nodes meeting, waking and asked, every
program built by `bin/b` and run by B, every file compared by B. No shell, no Python, no tool but Linux itself. The language reference is at the top of `bcc.py`, the assembly's at the top of `bas.py`.

## Verified

- **The assembly** (checked with objdump, used only as a reference): 96,706 instructions, every register, scale and
  addressing form, decode to exactly what was meant.
- **The kernel, to the byte.** `count` on every source in `B-store` (68): every `.cnt` identical to the byte, every
  name reproduced. Against the C `b count` on the edges: empty, 1 to 7 random bytes (shorter than each order), one
  symbol repeated, every byte value, 200,000 random bytes, 300,000 zeroes: 12 of 12 identical.
- **Time** (Webster's dictionary as written, Legion 5; B and gcc best of three, alternating):

  | input | C `b count` | B `count` | C, same method as B (gcc -O2) | B against gcc |
  |---|---|---|---|---|
  | 1,000,000 bytes | 1.58 s, 36 MB | **0.25 s**, 27 MB | 0.26 s | 1.04× faster |
  | 5,000,000 bytes | 7.86 s, 169 MB | **1.32 s**, 109 MB | 1.45 s | 1.10× faster |
  | 27,963,280 bytes | 31.22 s, 915 MB | **7.39 s**, 534 MB | 7.74 s | 1.05× faster |

  All outputs identical at every size.

What the measurement says. Against the C kernel, B is 4.2 to 6.3 times faster with 60 % of the memory, and most of
that is the structure's own work: order a is order a-1 refined by one symbol, two counting passes per order, no
comparisons, against the C kernel's sort of every (view, symbol) pair at every order. Against the same method written
in C and compiled by gcc -O2, B is now 1.04 to 1.10 times faster: B's own machine code is at least as good as gcc's on
this work. At 28 MB both are bound by memory traffic (the passes scatter across arrays far larger than the cache), so
the remaining margin is small and should not be read as more than it is.

What closed the gap from the first compiler (which was up to 1.45 times slower than gcc):
- **Each walk holds its own values in registers**: chosen from what the walk itself uses most (a branch counts a
  quarter, a whole's base double, since it lies on the path to every value read from it). A value the enclosing walk
  holds stays in the same register; values move between memory and registers only where a walk begins and closes.
- **Adding where the value is held**: `N[x] += 1` is one instruction (`ADDMI4`), not a load, an add and a store.
- **Index ± n folds into the address**: `TC[m - 1]`, `N[c - 1]`, `N[x + 1]` compute nothing at run time.
- **Values go straight to their register**: `p = P[i]` loads into p's register.

Two errors found on the way, both fixed and now tested: a nested walk could displace its parent's limit without
keeping it (the parent stopped after one step), and `say` with several values could show a value an earlier item had
disturbed (present in the first compiler too; `tests/first.b` now catches it).

## The model

A reader holds a state (a source's counts) and what its own reading has added (growth), and before every symbol says
how strongly it expects each of the 256, as integer frequencies (SPEC 4). It also holds a place in what it has already
read or holds: when the last 12 symbols stood somewhere before (in the message itself, then in each source's own
text, sources in ascending order of name), it follows that place, leans towards what came next there as
far as following has held before (SPEC 4.1), and moves on with every symbol. The coder's range [low, high] narrows to
each symbol's share; what is settled leaves as bits, and what is not yet settled is carried forward. Sender and
receiver are the same reader, so the remainder is all that travels.

The structure's own work here: within one reading, every symbol no order has touched holds the same frequency, so the
untouched move as one value and only the touched are computed on their own. SPEC 4 as written divides for all 256
symbols at every order (the C kernel does: up to 1,536 divisions a symbol); the B reader does it for the handful that
differ, with the same integers as the result.

- **To the byte, both ways** (`tests/model_test.sh`): 147 cases. Every store source as a message against the next
  source's state, growing and still; an empty message, one byte, one byte repeated, random bytes, each against a
  source, still, and against an empty state; a source against its own counts. In every case B's message equals C's,
  B reads C's message back to the text, and C reads B's.
- **Against several sources, following their texts, to the byte, both ways** (`tests/store_test.sh`, against
  `b store send` / `b store receive`): 15 cases; stores of 1, 3, 10 and all 68 sources; as messages, a source outside
  the store, a source's own text, the same with a line changed every 40 lines (following meets its place, loses it,
  finds it again), and two sources joined. A source's own text, 26,394 bytes, against a store holding it: 104 bits.
- **Time** (2,000,000 bytes of Webster, as written; growing; one run each):

  | state | C send / receive | B send / receive | bits per symbol |
  |---|---|---|---|
  | empty | 24.98 s / 24.70 s | **16.71 s / 17.04 s** | 2.228 |
  | 5,000,000 bytes of Webster's counts | 40.07 s / 40.36 s | **19.50 s / 19.28 s** | 2.016 |

  Against a store (`ssend` / `sreceive`): 5,000,000 bytes of Webster's counts and text as the state, a message of
  2,000,000 bytes of which the first half stands in that text: C 43.75 s / 43.53 s, **B 21.19 s / 20.90 s**,
  1.014 bits per symbol, messages identical, both read back exactly.

  The B reader is 1.45 to 2.1 times faster; it uses 30 % more memory (164 against 126 MB), since it makes room for
  every growth entry the message could add instead of growing as it goes. Against a store it uses 2.6 times C's memory
(531 against 206 MB): it copies each source into one region instead of mapping it, and holds the texts' closures in a
hash table kept half empty where C keeps a sorted list.

One error found on the way, in my own reading of the spec: 2²⁰ − 256 written as 1,047,808 (it is 1,048,320). A Python
transcription made with the same slip agreed with it; the C kernel did not, and that is what found it.

## Merge and meet

`merge D A B` (the union of two ascending sets, each value once) and `meet X reach IP PORT` / `meet X listen PORT for
S` with `pass`, `hear` and `part` (a byte stream between two nodes) are acts of the language; around them, so that a
node needs nothing but B: `take`/`give` with paths built in a whole, `list` (a directory), `random` (the system's
randomness), `name W from arg E`, `text W "bytes"`, `>>>` (shift keeping the sign, for signed arithmetic).

The node (`meet.b`) is SPEC section 7, written in B over the reader and coder, the kernel's counts as an act
(`counts.b`), SHA-512 (`sha512.b`) and Ed25519 (`ed25519.b`, step for step as the C kernel's, constants computed from
their definitions). Its key is made on first use and kept `-rw-------`; it is never shown.

- **SHA-512**: equal to `sha512sum` on 14 lengths, every padding boundary among them (0, 111, 112, 127, 128, 239,
  240, ...).
- **Ed25519**: RFC 8032 tests 1-3 pass; on 60 random seeds and messages (0 to 3,000 bytes) B's public key, signature
  and verdicts (on the message, and on it with one bit changed) equal the C kernel's. A signature: 27 ms.
- **Meetings** (`tests/meet_test.sh`, on 127.0.0.1, every node with its own new key): a B node reaches a C node; a C
  node reaches a B node; a B node reaches a B node (30 and 44 of the store's sources, overlapping: both leave with all
  68, state 9c23b82c66a6f498, the store's own). Every time: both prove their keys, both end in the same state, which
  each B node names itself by merging what it held with what it received; every received file equals the original;
  each knows the other as a peer. A node claiming an id it holds no key for is refused, and nothing is taken.

## B writes B

`bas.b` is `bas.py` in B; `bcc.b` (with `cc/front.b`: names, `use`, tokens; `cc/parse.b`: the nodes; `cc/gen.b` and
`cc/stmt.b`: the analysis, a walk's registers, values, conditions, every act, the runtime and the data) is `bcc.py` in B,
making every decision in the same order: the same registers, the same labels, the same lines. What made it possible in
the language: `local` (an act's own names, held in its frame, so an act may do itself), and `give ... runnable`.

- **The assembler**: on the assembly of every program here, and on 125,551 lines covering every instruction form
  (every register, scale, width and addressing, jumps, data labels, escapes), `bas.b`'s executable is byte for byte
  `bas.py`'s.
- **The compiler**: on all 15 programs here (the kernel, the model, the node, the tests, the assembler, and itself),
  `bcc.b`'s assembly is line for line `bcc.py`'s, from absolute and relative paths. It compiles itself (20,708 lines of
  assembly) in 0.02 s.
- **The fixed point**: Python builds `bcc` and `bas` once (stage 0); stage 0 builds stage 1, 1 builds 2, 2 builds 3.
  When bcc.b and bcc.py made the same decisions, every stage was the same bytes. Since acts got registers, stage 0
  (built by Python) writes the old code and stage 1 the new; stage 1 writes the same assembly as stage 2, and stages 2
  and 3 are the same bytes. `tests/run.sh` checks the fixed point every time.
- **Everything, built by B**: the whole suite (the kernel against store and C, the model, several sources, the four
  meetings) passes with every program built by `bin/bcc` and `bin/bas`, and no Python in the build. The kernel, so
  built, still runs at least as fast as gcc -O2 on the same method (1.29 against 1.32 s on 5 MB; 7.49 against 7.80 s
  on 28 MB), with r5 now held for acts' frames (ten registers for walks instead of eleven).

## Against gcc, on other work

`bench/run.sh TEXT` runs eight kinds of work written the same way in B and in C, B built by B, C by gcc -O2, -O3 and
-O3 -march=native; every build must give the same result. Results and what they mean: `bench/RESULTS.md`. In short:
level with gcc where memory decides (sieve, hash table, heapsort: 0.93 to 0.98 of gcc's speed); slower on calls
(quicksort 0.88, fib 0.19), long arithmetic chains (SHA-512 0.76) and loops gcc vectorizes (matmul 0.22). B is not faster than C in general; the count kernel is
faster than the C kernel because of its method, and level with gcc on that same method.

## Registers for acts

`bcc.b` now gives an act's body registers as a walk gets them: the positions it uses enough to pay for a register
(four uses; a use inside a walk counts eight), its own names never loaded on entry (they have no value yet) nor stored
on leaving. An act keeps the registers it uses for whoever did it (it saves them on entry and gives them back), and
`do X` puts back only the held positions X, or any act X does, reads or writes, and reloads only those it writes
(`cc/acts.b` works these out for every act, over who does whom). Quicksort went from 0.61 to 0.87 of gcc's speed;
everything else held, the suite passes, and the toolchain reaches its fixed point again.

## Scratch registers and rotations

A rotation, `(x >> n) | (x << 64 - n)` in either order, is one `ror` (`RORI` in the assembly, in `bas.b` and `bas.py`,
checked against objdump on every register). When the other side of an operation or a comparison is itself computed,
it waits in a free register (r11 unless what follows reads a whole's base from memory, r2 unless it divides, else a
register no position holds, which an act then keeps for whoever did it) instead of on the stack. SHA-512 went from 0.52
to 0.74 of gcc's speed; nothing else changed; the suite passes and the toolchain reaches its fixed point.

## Values computed where they go

`bcc.b` computes a value into a given register, not always into r0 and then copied: an assignment to a position held
in a register is computed in that register (when the position is read, if at all, only as the leftmost value, computed
there last); the computed side of an operation or a comparison goes straight into its free register; into a position's
register the left side goes first and every right side through r0, so a long chain of operations needs no other
register; and outside acts, where there is no frame, r5 holds a position too. SHA-512's round went from 76 instructions
to 59 and from 11 pushes to 2 (0.74 to 0.76 of gcc: the round is bound by values that still pass through memory, 14
alive against 11 registers); matmul 0.18 to 0.22. One error on the way, caught by `tests/first.b` before anything else
was built with it: a helper act read a name that `binop` held as its own (`local`), and wrote every operation to r0.

## B on its own problems

`bench/problems.sh TEXT STORE C-B` measures B on the problems it is built for, against established tools on the same
problem, each solving it its own way, every round trip exact (`bench/PROBLEMS.md`, with what it says). With reading 7:
carried alone, B is the smallest on every text measured (prose 2.157 bits per symbol against bzip2 2.352 and xz 2.421;
code 1.704 against xz 1.787; the store's mixed texts 1.145 against 1.182; a sorted word list 1.576 against 1.746).
Against what both hold, B is the smallest on every case without being told where to look (0.959 against xz 1.128 and
zstd `--patch-from` 1.147; with nothing of the text held, 1.905 against 2.238; lightly edited code 1,242 bytes against
reading 1's 1,247 and zstd `--long`'s 1,248). Two holders become one state in fewer bytes than rsync moving only the
texts (59,494 against 81,258 for new sources; 2,159 against 34,682 for edited copies). Counting is about 4 times faster
than the C kernel. B is about 5.5 times slower than xz to pack, and its receiver does as much work as its sender.

## Reading 2: the reader's reach

Reading 1 (SPEC 4, what C nodes read) follows a place only after 12 symbols repeat there. Reading 2 (`send2`,
`receive2`) holds two places, each moved by every symbol read: the long place (the longest place first, as reading 1,
and when none is found the most recent place of the last 3 symbols), and a second place, after where the symbol just
read was last read (after a line's end: the start of the line before), which leans too unless the long place is
following a held text. The sorted word list went from 2.869 to 1.792 bits per symbol (xz 1.746), code from 1.998 to
1.938; prose, the store's texts and the texts read against what is held got slightly smaller; the edited code about
even (1,079 to 1,119 bytes; zstd 1,088). Its messages say which reading they were read with, and a reader of the other
refuses them. Two B nodes meeting read their exchange with reading 2 (each says so in the last byte of its address,
which a C node reads as 0 and never shows); a B node and a C node read with reading 1, the bytes of SPEC 4 exactly.
What was tried and not kept, and why: `bench/PROBLEMS.md`.

## The reader's speed

What the message has added (growth) is now kept by view, each view's (symbol, count) entries together in one region
(a view that fills moves to twice the room), where they were linked one by one across three arrays. Every message is
the same to the byte (the suite against C; reading 2 against itself); reading is 13 % faster (500 KB of prose, reading
2: 2.71 to 2.35 s, both ways). Counted per symbol, the reader does about 530 mixing steps (a division each), walks
about 170 growth entries to read and 130 to add, and scans about 180 entries to find the favourite for its two leans;
switching parts off, the divisions are about 20 % of the time, the lean 15 %, following 19 %.

Phase 4 (`PLAN.md`) took the rest of what could be taken with the same bits: a source's keys found by hashing, not
halving; the leans' rescaling and reading 1 and 2's blend with one division per lean or order, not one per symbol
(a multiplication and one comparison of the remainder, exact); growth's table in one region; one lookup where
following made two. Every message the same to the byte; there and back, reading 1 4.21 to 3.75, reading 2 4.68 to
4.08, reading 3 2.82 to 2.34 microseconds a symbol.

## An act's names are its own

In an act, every name is the act's own, held in its frame for each doing of it, unless the act shares it: `shares a b
c`, first in the act, names the program's positions it reads or writes. The program's own names (outside every act) and
every whole are the program's. So an act's working names (a walk's position, a carry, a result on its way) can no longer
be disturbed by another act that happens to use the same name; four errors came from that before. Every act of every
program was moved over by `tools/shares.py` (what each act needs from outside, or gives to a reader outside, worked out
from the programs as they were); every message is the same to the byte, and reading is 5 to 7 % faster. `local` is
still read, and now says what is so anyway. An act's own names start at 0 each time it is done, and both compilers
refuse an act that reads one of its own names but never writes it (the sign of a name it should have shared).

## Reading 3

`SPEC-reading3.md`, `send3`, `receive3`: reading 2's places with SPEC 4's blend of orders computed as what it is, a
weighted sum: each order's counts weighted once (weights from the highest order down, each order's share of what is
left), every symbol no order saw one value, one shift where reading 2 rounds after every order for every symbol. On
the frozen corpus (`bench/reader.sh`): the same bits as reading 2 (at most 8 bytes in 500 KB), 40 % faster, 2.82
microseconds a symbol there and back (reading 1: 4.23; after phase 4, 2.34 and 3.75). Two B nodes meet in reading 3, falling back to reading 2, and
to reading 1 with a C node.

## Reading 4: what the message taught fades

`SPEC-reading4.md`, `send4`, `receive4`: reading 3, with each view of what the message has grown halved (rounded up)
once its total passes a limit by order, and the second place's record of how far it held halved once tried 256 times.
`bench/account.b` (each symbol's cost and the places it stood in) showed where code's bits went: most on symbols
neither place foresaw, where the blend weighed all that was ever read alike. Against nothing held, in bytes:

| text | reading 3 | reading 4 | xz -9e |
|---|---|---|---|
| code | 69121 | 64414 | 65036 |
| store (mixed texts) | 55294 | 51027 | 50424 |
| words (a sorted list) | 113286 | 103189 | 108892 |
| english | 142437 | 138234 | 156116 |

On six 400 KB texts outside the corpus (C headers, Python, manual pages, licence texts, more words, more prose):
3 to 9 % smaller than reading 3, and smaller than xz -9e on each. Against what is held it is the same or better.
Two B nodes meet in reading 4, falling back to 3, 2, and to 1 with a C node.

## Reading 5: the orders below get their share

`SPEC-reading5.md`, `send5`, `receive5`: reading 4, with each symbol a view has seen counting twice in the share it
leaves to the orders below (2u / (N + 2u) where SPEC 4 has u / (N + u)). Weights learned from how each order did
lately were tried first (`SPEC-reading5.md`, section 2): they found the same thing, slowly, and were worse against a
held text. Against nothing held, in bytes:

| text | reading 4 | reading 5 | xz -9e |
|---|---|---|---|
| code | 64414 | 62169 | 65036 |
| store (mixed texts) | 51027 | 49049 | 50424 |
| words (a sorted list) | 103189 | 98490 | 108892 |
| english | 138234 | 135758 | 156116 |

Against a held text 3.6 % smaller (half: 60220); the same time; two B nodes meet in reading 5 (falling back to 4 to 1),
their exchange 6 % smaller than with reading 4.

## Reading 6: a held text's continuation is read as that text

`SPEC-reading6.md`, `send6`, `receive6`: reading 5, with the long place looked for also while a short one is followed,
and near a held text (within 24 symbols of following one) the second place quiet and (within 12) growth not faded.
Reading 5 had lost lightly edited code against its original to reading 1 and zstd; reading 6 wins it (1,154 bytes
against 1,168 and 1,169), is a little better on every other text, held or not, and level on the meeting. Two B nodes
meet in reading 6, falling back to 5 to 2, and to 1 with a C node.

## Reading 7: eight decisions a symbol

`SPEC-reading7.md`, `reader7.b`, `send7`, `receive7`: reading 6's blend, each symbol read as 8 binary decisions, lowest
bit first. A decision needs only the mass of one half of the symbols left, so a view that holds many symbols keeps a sum
for every half and answers with one number; nothing computes the frequency of all 256, and the receiver does not search
them. Against reading 6: 5 % faster on the whole (21 % on the store's texts, 11 % against a held text, 10 % slower on a
sorted list), level carried alone, smaller against what is held (half 1.7 %, the meeting 2.3 %). Two B nodes meet in
reading 7, falling back to 6 to 2, and to 1 with a C node.

## Reading 8: where what is held stands

`SPEC-reading8.md`, `send8`, `receive8`: reading 7, with a second place for what is held: within the message's own
counts (as reading 7), or below all of them. A held text in the message's own language belongs within; one that is
only built the same way belongs below. The sender reads both and keeps the smaller, marking which; the receiver reads
as marked. The sender chooses from the structure before reading: within when at least 1 in 16 of the message's
12-symbol closures stand in a held text. On the frozen corpus, the same bytes as reading 7, in the same time.

## The structure (`band.b`)

B's own acts for the structure: a position is a place (n mod 3) and a quarter (n mod 4), closing together at 12; a
twist is a twelfth of a turn, held exactly in whole numbers (zeta^4 = zeta^2 - 1), whose third carries the place and
whose quarter carries the quarter; taking away is adding the rest of the lap; a walk turns each step by its own twist
and what does not come back is its remainder. `tests/band.b` finds every closing by walking: the band and the twist
home first at 12, a steady walk back after 12 steps and no sooner, a walk cancelled by the same walk half a lap on.

## Reading on the structure (`closure.b`)

`closure WHOLE TEXT K`: a text read where its walks close, nothing counted. Around each position, the K symbols
arriving and the K leaving (half a lap away) are walked on the structure (`band.b`); the whole is indexed by the two
remainders, and each position of the text is read as the symbols standing where its own walks close in the whole, at
the longest walk that closes (K first, down to 1). 500,000 symbols of prose never seen, against a whole of 1,000,000
of the same dictionary, walks of 6 down to 1: 99.4 % read; the symbol among those met at 88.5 %, 3.15 met on average;
where one symbol is met (64 % of positions) it is the symbol 90.2 % of the time; 1.6 s.

Tried and not kept: walks of different lengths each side (every split of a total, the longest total first, the symbol
read where all closing walks agree). More positions are read to one symbol (79.3 % against 63.7 %) and more to exactly
the right one (67.8 % against 57.5 %), but a single symbol is right less often (85.5 % against 90.2 %), at 10 % of
positions the closing walks agree on no symbol at all, and it takes 12.3 s and 788 MB against 1.6 s and 100 MB.

Four is the structure's exact span: a walk's remainder is four whole numbers, and over the 1,000,000 symbols held every
stretch of 1 to 4 symbols has a remainder of its own (74,242 stretches of 4, 74,242 remainders), while from 5 on
different stretches fold onto one remainder (3.9 % at 5, 1.1 % at 6, 5.4 % at 7), a fifth step coming back onto the
first and third (zeta^4 = zeta^2 - 1). Walks of up to 4 each side read as well as up to 6 (88.6 % among those met;
90.3 % where one symbol is met). The folding does not make the walks disagree: with every side held to 4, 9.0 % of
positions still have walks closing in the whole on no common symbol. There the stretch before and the stretch after
each stand in the whole, but never around the same symbol: the text holds a combination the whole does not, its
remainder against what is held.

## Reading and growing (`grow.b`)

`grow WHOLE TEXT K`: the same reading, against a whole that grows as it reads. Once a position's walks are complete
(the reading has passed it by k), it stands in the whole at k; nothing stands there before it is read. Walks of 4
down to 1 (4 being the exact span):

| | fixed whole (held) | nothing held, built from itself | held, and growing |
|---|---|---|---|
| prose: read | 99.4 % | 99.3 % | 99.94 % |
| prose: the symbol among those met | 88.6 % | 90.0 % | 92.5 % |
| prose: symbols met on average | 3.16 | 2.60 | 2.19 |
| prose: one met, and it is the symbol | 90.3 % | 91.5 % | 93.4 % |

Prose read with nothing held, building only from what it has read, reads itself better than it reads against a
million symbols of the same dictionary. Code built from itself alone: 98.3 % read, the symbol among those met at
91.6 %, one met and right at 94.6 %.

Carrying by closure was estimated and not built: a receiver rebuilding in order has only the arriving walk, so each
symbol would travel as which one of the symbols met where that walk closes (or itself, if none of them). Uniform among
those met, prose alone takes 213,605 bytes (3.42 bits a symbol) against reading 8's 135,575, and half of it held
189,054 against 59,187. The reading's certainty comes from both sides being in view, which carrying in order never has;
carrying stays with the reader that counts.

## The node knows what it takes (`know.b`)

At each meeting a node reads everything it holds onto the structure (`know.b`: walks of 4 down to 1 each side, as
`grow.b`), and reads every source it takes against it: known where one symbol stands there and it is the symbol, new
where no walk closes. It says so for each source and for the meeting, and what it took stands in what it knows from
then on. The meeting itself is unchanged (the same bytes, the same state). Two nodes holding 30 and 44 of the store's
68 sources: one took 154,359 symbols, 88.3 % known, 596 new; one source of 26,394 symbols had a single new one.

## A store holds texts; what it knows, as remainder

At rest a node's store holds each source as its text alone (`NAME.txt`): the counts a meeting reads are the text's, and
the node makes them when it wakes (checking they give the source's name), and drops them when it rests. A source it
takes and already knows almost entirely (9 in 10 of its symbols known) is held as its remainder instead, when that is
smaller than its text: `NAME.rm` is the base (the names of every source the node held before the meeting) and the
source read against them with reading 8, written only once it reads back to the very text. Waking, the node rebuilds
those too (each once its whole base is there). `bmeet STORE wake` only wakes the store, for whatever else reads its
files (the C kernel, in `tests/meet_test.sh`). `drop path P` (or `drop arg N`) is the language's act for it: the file
is gone, and one that was not there is gone already.

Remainders taken in one meeting share their base, which is opened once when the node wakes (12 remainders: 0.85 to
0.30 s). A store of the repository's 53 texts: 340,657 bytes at rest (20 sources as remainders), where its texts and counts were
7,103,607. Waking it counts every text in 56 ms. An edited copy of `reader.b` (a line in 40 changed), 30,465 symbols,
95.6 % known: 206 bytes. Woken, a node gave every source to a node holding nothing, text and counts each equal to the
original byte for byte, in the same state; B against C unchanged.

## Asking a node (`ask.b`)

`bmeet STORE ask QUERY` reads the query on the structure against everything the node holds, as `know.b` reads: every
position of every held text stands at the place where its walks close (the first place kept). A query's position is
read at the longest walk that closes, which gives a place; standing there, the next symbol is one step ahead (the held
text's next symbol, or the query departs there); standing anew, one step back as far as the query and the held text
agree. Nothing is searched. The answer is the query's parts: each stretch of 6 symbols or more standing one after
another in a held text, with the source and line it stands at; what stands in no part is new to the node.

Then what follows, up to 400 symbols, each the next symbol at the place where all said so far (the query and the answer)
stands longest: every place the last 4 symbols arrive at (each place is chained to the one before where the same 4
arrive), each walked back as far as it agrees with what was said. The place followed is kept while no other agrees
longer, so the answer passes into another source only where the one it is in ends or another holds more of what was
said; it says where each pass happens. Every symbol comes from a held text.

On the repository's texts: two lines from `know.b` and `band.b` joined stand as those two lines, and what follows is
`band.b`'s own text; a query ending where `band.b` ends continues from the place in `bas.b` that agrees longest with its
end, into the act there; a sentence held nowhere verbatim stands as the parts it is made of (73 symbols: 71 in 10 parts
from 7 sources, 2 nowhere); three words held nowhere stand nowhere. An answer takes 0.35 s on 52 texts (337 KB). The
parts are what is held, word-sized where the query is new; what follows is held text, passing between sources at its
ends, not text none of them holds.

## A store holds texts; what it knows, as remainder

At rest a node's store holds each source as its text alone (`NAME.txt`): the counts a meeting reads are the text's, and
the node makes them when it wakes (checking they give the source's name), and drops them when it rests. A source it
takes and already knows almost entirely (9 in 10 of its symbols known) is held as its remainder instead, when that is
smaller than its text: `NAME.rm` is the base (the names of every source the node held before the meeting) and the
source read against them with reading 8, written only once it reads back to the very text. Waking, the node rebuilds
those too (each once its whole base is there). `bmeet STORE wake` only wakes the store, for whatever else reads its
files (the C kernel, in `tests/meet_test.sh`). `drop path P` (or `drop arg N`) is the language's act for it: the file
is gone, and one that was not there is gone already.

Remainders taken in one meeting share their base, which is opened once when the node wakes (12 remainders: 0.85 to
0.30 s). A store of the repository's 53 texts: 340,657 bytes at rest (20 sources as remainders), where its texts and counts were
7,103,607. Waking it counts every text in 56 ms. An edited copy of `reader.b` (a line in 40 changed), 30,465 symbols,
95.6 % known: 206 bytes. Woken, a node gave every source to a node holding nothing, text and counts each equal to the
original byte for byte, in the same state; B against C unchanged.

## Asking a node (`ask.b`)

`bmeet STORE ask QUERY` reads the query on the structure against everything the node holds, as `know.b` reads: every
position of every held text stands at the place where its walks close (the first place kept). A query's position is
read at the longest walk that closes, which gives a place; standing there, the next symbol is one step ahead (the held
text's next symbol, or the query departs there); standing anew, one step back as far as the query and the held text
agree. Nothing is searched. The answer is the query's parts: each stretch of 6 symbols or more standing one after
another in a held text, with the source and line it stands at; what stands in no part is new to the node; and what
follows where the query's end stands, in the held text there.

On the repository's 52 texts: `act know_slot {act bturn {` stands as two parts, `know.b` line 68 and `band.b` line 33,
and what follows is `band.b`'s own text after its line. A sentence held nowhere verbatim stands as the parts it is
made of (73 symbols: 71 in 10 parts from 7 sources, 2 nowhere). `zebra quantum violin` stands nowhere. An answer takes
0.6 s, most of it placing every held position (337 KB, walks of 4 down to 1). The parts are what is held, word-sized
where the query is new; joining them into something none of them says is not done.

## A store holds texts; what it knows, as remainder

At rest a node's store holds each source as its text alone (`NAME.txt`): the counts a meeting reads are the text's, and
the node makes them when it wakes (checking they give the source's name), and drops them when it rests. A source it
takes and already knows almost entirely (9 in 10 of its symbols known) is held as its remainder instead, when that is
smaller than its text: `NAME.rm` is the base (the names of every source the node held before the meeting) and the
source read against them with reading 8, written only once it reads back to the very text. Waking, the node rebuilds
those too (each once its whole base is there). `bmeet STORE wake` only wakes the store, for whatever else reads its
files (the C kernel, in `tests/meet_test.sh`). `drop path P` (or `drop arg N`) is the language's act for it: the file
is gone, and one that was not there is gone already.

Remainders taken in one meeting share their base, which is opened once when the node wakes (12 remainders: 0.85 to
0.30 s). A store of the repository's 53 texts: 340,657 bytes at rest (20 sources as remainders), where its texts and counts were
7,103,607. Waking it counts every text in 56 ms. An edited copy of `reader.b` (a line in 40 changed), 30,465 symbols,
95.6 % known: 206 bytes. Woken, a node gave every source to a node holding nothing, text and counts each equal to the
original byte for byte, in the same state; B against C unchanged.

## Asking a node (`ask.b`)

`bmeet STORE ask QUERY` reads the query on the structure against everything the node holds, as `know.b` reads: every
position of every held text stands at the place where its walks close (the first place kept). A query's position is
read at the longest walk that closes, which gives a place; standing there, the next symbol is one step ahead (the held
text's next symbol, or the query departs there); standing anew, one step back as far as the query and the held text
agree. Nothing is searched. The node says where the most of the query stands one symbol after another (the source and
its line) and, when the query stands there to its end, what follows there in the held text.

On the repository's 52 texts: `act know_slot {` stands in `know.b` at line 68, all 15 symbols, and what follows is that
act; a sentence held nowhere verbatim stands where its longest part does (17 of 46 symbols); `zebra quantum violin`
departs from all of it. An answer takes 0.6 s, most of it placing every held position (337 KB, walks of 4 down to 1).
The first place kept is the weakness: a walk of 4 each side that closes in many places stands only at the first, so
the step ahead and back is what finds the right one.

## C built by B (`cb`)

`cb` builds C programs with nothing but B: the C files preprocessed, parsed and typed (`cb/pre.b`, `cb/parse.b`), written
in the B assembly (`cb/gen.b`); the C library they are given, written in B on Linux alone (`cb/lib.b`, with exact IEEE
doubles in `cb/float.b` and wide numbers in `cb/big.b`), compiled by B's own compiler; both assembled by B's assembler.
No C compiler, assembler, linker or C library takes part. A C function is shaped as a B act; every value is held as C
means it (signed sign-extended, unsigned zero-extended, narrowed after each operation); doubles are rounded to the
nearest, ties to even, as the machine rounds them, and `%f` gives a double's exact value rounded half to even, as glibc
does. For this, B stands directly on Linux: `sys` (a system call), `@W` (where a whole begins), `view` (a whole of any
memory) and `call` (code at an address, done as an act).

The C kernel (BeTeR-Kernel, `b/`), built by `cb` from its own source:
- its SHA-256, SHA-512 and Ed25519 vector programs: every published value right, every output the same bytes as gcc's;
- `basm`: on its programs (`read.b`, `sync.b`, `mediate.b`), what it says, how it ends and every file it writes, the same
  bytes as gcc's `basm`;
- `b`: `tests/run.sh` with it in place of gcc's `b`: every source counted identically, the model's 147 cases and the
  store's 15 identical both ways, all four meetings (B nodes and C nodes) in the same states as with gcc's `b`, the
  impostor refused; side by side with gcc's `b` on 24 commands (build, hash, merge, diff, apply, ask, count, send,
  receive, mediate, audit), every output, exit and file the same bytes.

C can be built from B; B is built from nothing of C (`bin/b` rebuilds itself). The C library's limits: host names that
need DNS are not resolved (numeric addresses and `localhost` are); `%e`, `%g` and `%a` are not given (the kernel uses
none); `log2` (the kernel's trace only) is accurate, not glibc's to the last bit. The C kernel built by B runs about four
times slower than gcc's (`tests/run.sh` 4 m 18 s against about 1 m): the code is written for exactness first.

## The plan

`PLAN.md`: where B stands, what decides whether it lasts, and the phases (a frozen corpus and the reader's benchmark,
`bench/reader.sh`; reading 2 written down, `SPEC-reading2.md`; the reader faster with the same bits; a reading designed
to be cheap; an act's names its own by default), with what each step gave.

## Not yet

- The node: IPv4 addresses as numbers only (no names, no IPv6).
- `bcc.b` reports errors more briefly than `bcc.py` (the line, and what it could not read).
- On B's own problems (`bench/PROBLEMS.md`): the time per symbol (about 2.5 us each way, xz about 0.4 to pack).
- Memory against a store: mapping sources in place instead of copying them, and a tighter closure index.
