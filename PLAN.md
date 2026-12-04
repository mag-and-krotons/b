# B: the plan

## Where B stands

- **The kernel** (counting, SPEC 2), **the model** (reading and carrying only the remainder, SPEC 4, 5) and **the node**
  (meeting, SPEC 7) are written in B and verified against the C kernel to the byte (`tests/run.sh`). B builds B.
- **On its own problems B is ahead** where the problem is its structure's: reading against what both hold (0.993 bits per
  symbol against xz 1.128), two holders meeting (fewer bytes than rsync; many times fewer for edited sources), prose
  (2.198 against bzip2 2.352), counting (4 times the C kernel). It is behind on code and mixed text carried alone, and
  it is slow: about 4.7 microseconds a symbol, both ways (`bench/PROBLEMS.md`).
- **Where it was made to imitate C** (the workloads in `bench/RESULTS.md`), it can at best tie. That is not where B's
  work is measured any more.

## What decides whether it lasts

1. **Measurements that hold still.** A fixed corpus and a recorded baseline; every change judged on bits and time
   together, every round trip exact.
2. **Every reading written down.** A reading is part of the protocol: another implementation must be able to build it
   from a text, as SPEC 4 lets it build reading 1.
3. **Names that cannot be disturbed.** Four errors so far came from acts sharing names they did not mean to share (the
   meeting's connection and Ed25519's carry; the compiler's accumulator; a walk's position and the act that named
   things; the decoder's value and the reader's growth). Each was caught by the tests, after the fact.

## The phases

| phase | what | done when |
|---|---|---|
| 0 | a frozen corpus (`bench/corpus/`) and `bench/reader.sh`: bits and time for readings 1 and 2, both ways, every round trip checked, against a recorded baseline | the baseline is recorded |
| 1 | reading 2 specified (`SPEC-reading2.md`): its places, its message mark, how two B nodes agree on it | the text alone would let another implementation match it |
| 2 | the reader faster with the same bits, one measured step at a time | a step gains less than it costs to keep |
| 3 | reading 3: a reading designed to be cheap (each order mixes only what its view saw; what it did not see moves as one), judged on bits and time against reading 2 | adopted only if it is no worse on bits and much faster |
| L | the language: an act's names its own by default, the names it shares declared (`shares ...`), every program moved over and the toolchain to its fixed point | no name is shared that was not declared |
| 4 | the reading's remaining time, with the same bits: one measured step at a time, as phase 2 | a step gains less than it costs to keep |
| 8 | the reader's time where it is spent: on every entry of every view, several times a symbol | a reading whose work at a dense view does not grow with the symbols it holds, no worse on what B holds |
| 7 | the one problem of B's own where reading 5 lost (a held text lightly edited): account by switching parts off, change only what it points to | the case won, nothing else B holds made worse |
| 6 | the orders weighted by how well they have done: each candidate measured on the corpus and on texts it does not hold, against reading 4 | a new reading only if a rule that is simpler to state does not do as well |
| 5 | code and mixed text carried alone: account for where the bits go (`bench/account.b`), and change the reading only where the account points | a new reading, specified, no worse on what B holds, and better on texts the corpus does not hold |

Order: 0, 1, 2, L, 3, 4, 5, 6, 7, 8: done. Next: see the end of this file.

## Rules for every step

- Reading 1 never changes: `tests/run.sh` against C after every change to the reader, coder or node.
- A change that should keep the bits must keep them on the whole corpus, both ways.
- A change that changes the bits is a new reading, specified, and measured against the one before on the whole corpus.
- Results that went against expectations are written down with the reason, beside the ones that did not.

## Progress

| phase | step | result |
|---|---|---|
| 0 | frozen corpus (`bench/corpus/`, with checksums) and `bench/reader.sh` | baseline recorded: reading 1 4.39, reading 2 4.99 microseconds a symbol, there and back |
| 1 | `SPEC-reading2.md` | reading 2 written down: its two places, the message mark, the meeting mark |
| 2 | growth kept by view, each view's entries together | 13 % faster, every byte the same (before the baseline: 2.71 to 2.35 s on 500 KB of prose, reading 2) |
| 2 | the favourite found while mixing, not by scanning before each lean | reading 2 3 % faster (4.99 to 4.83), reading 1 level; every byte the same |
| L | an act's names its own unless it shares them (`shares ...`, first in the act); every act of every program moved over by `tools/shares.py`; both compilers; the toolchain to its fixed point | every message the same to the byte on the whole corpus and against C; 219 acts declare what they share; reading 5 to 7 % faster (fewer names to put back around each call: reading 1 4.17, reading 2 4.63 microseconds a symbol); `tests/names.b` shows a walk no longer disturbed by an act that walks with the same name, and a late `shares` refused |
| 3 | reading 3 (`SPEC-reading3.md`): SPEC 4's blend of orders unrolled, each order's counts weighted once (weights in units of 2^40, from the highest order down), every symbol no order saw one value, one shift where reading 2 divides 530 times a symbol | the same bits as reading 2 on the whole corpus (at most 8 bytes in 500 KB either way), 40 % faster (4.66 to 2.82 microseconds a symbol), every round trip exact; two B nodes now meet in reading 3 (falling back to 2, and to 1 with a C node) |
| L, after | every act's frame set to 0 when it is done (an act's own names start at 0, as the program's do); both compilers refuse an act that reads one of its own names and never writes it | the error that crashed `send3` before its first run (an act reading `reading` without sharing it) is now a compile error |
| 4 | each order's search in a source by hashing its keys (a table built when the sources are opened), not by halving | reading 3 against a held source 9 % faster (the halving touched about 20 places in memory a view), 2 to 4 % elsewhere |
| 4 | the leans' rescaling and reading 1 and 2's blend without a division per symbol: one division per lean (or order), then a multiplication and one comparison of the remainder, exact | reading 1 and 2 about 10 % faster, reading 3 about 8 % |
| 4 | growth: its table in one region, 4 words a slot; the view freq found used again by add; a view not met means no longer one was | about 1 %: the lookups were not where the time was |
| 4 | reading 3: growth alone at an order goes straight into the order's entries | 4 % |
| 4 | following: one lookup a step where there were two; closure and place side by side | 2 % |
| 4, all | every message the same to the byte on the whole corpus and against C | reading 1 4.21 to 3.75, reading 2 4.68 to 4.08, reading 3 2.82 to 2.34 microseconds a symbol, there and back |
| 5 | the account (`bench/account.b`: every symbol's cost and the places it stood in) | on code, 57 of 69 KB go on symbols neither place foresaw (about 6.7 bits each); choosing places better (longest agreement, more lengths) made them right at most 1 % more often |
| 5 | reading 4 (`SPEC-reading4.md`): what the message grows fades, each view's counts halved past a limit by order (250, 250, 10, 10, 20, 20) | code 69121 to 64558, store 55294 to 51658, words 113286 to 103537, english 142437 to 138191; on six texts the corpus does not hold, 3 to 9 % smaller |
| 5 | the record of how far a place held fades too | the long place's: store 1.3 % smaller, but the edited code against its original 12 % larger: not taken; the second place's alone: nearly all of the gain, nothing lost: taken |
| 5, all | reading 4 adopted: B nodes meet in it (falling back to 3, 2, 1); every round trip exact; readings 1 to 3 unchanged to the byte | against xz -9e: code 64414 (xz 65036), words 103189 (108892), english 138234 (156116), store 51027 (50424, still 1.2 % behind); 2.39 microseconds a symbol, 3 % slower than reading 3 |
| 6 | learned shares, from how often a view met a symbol it had not seen | far worse (code 74882 against 64414): in a blend the orders below share the mass among seen symbols too, not only catch new ones |
| 6 | learned shares, moved by each symbol's gradient (by sign alone: far worse; by its size: 3 % better than reading 4) | of that 3 %, all but 0.16 % came from starting at a larger share; and it was worse against a held text |
| 6 | reading 5 (`SPEC-reading5.md`): each symbol a view has seen counts twice in its share left below, 2u / (N + 2u), fixed | corpus and six outside texts 827423 to 802485 bytes (3 %); half 62454 to 60220; the same time; B nodes meet in it, their exchange 6 % smaller; smaller than xz -9e on every text carried alone: code 62169 (65036), store 49049 (50424), words 98490 (108892), english 135758 (156116) |
| 7 | the account of the edited code (reading 5 1102, reading 1 1047 on the corpus): the short place kept the long one from being looked for (38 bytes); the second place leaned where the held text knew better (12); growth faded where the statistics were the held text's (13) | each part switched off alone, on the corpus and at the problems' scale |
| 7 | reading 6 (`SPEC-reading6.md`): the long place looked for also while a short one is followed; within 24 symbols of following a held text the second place quiet, within 12 growth not faded | edited code 1102 to 1039 (reading 1 1047); at the problems' scale 1154 (reading 1 1168, zstd `--long` 1169); half 60220 to 60200; prose apart from the held text 123803 to 123372; text carried alone a little smaller; the meeting level (60853 to 60868); the same time |
| 7 | the second place quiet for good once a held text was followed | half 59936, the best, but the meeting 0.6 % larger: a store text touches a held one for a phrase and stays quiet to its end; not taken |
| 8 | where reading 6's time goes, part by part: with a held text the source lookups were a third of it; stopping a source's search at its first missing order, and one record per view beside its key, changed nothing | the time is the work on each entry of every view (merge, weigh, sum, every symbol's frequency, the coder's walk, both leans), not memory |
| 8 | reading 7 (`SPEC-reading7.md`): each symbol as 8 binary decisions, lowest bit first, on the same blend; each decision needs only one half's mass; dense views (growth's orders 0 and 1, sources' views of more than 16 symbols) keep a sum for every half | the same bits with or without the sums; against reading 6: meeting 60868 to 59494, half 60200 to 59187, apart 123372 to 122454, alone level, edited code 1039 to 1049 (level at the problems' scale); 2.41 to 2.30 microseconds a symbol (store 21 %, half 11 % faster; words 10 % slower) |
| 8 | tried on the way: highest bit first (text shares its high bits: 1.57 s against 1.49), a branch on the bit in the split (1.49 against 1.33), u as the largest contributor's instead of the sum (worse on every held case) | not kept |

What phase L taught: the first migration was wrong in one place, and the tests caught it. Its rule took a name written
before a `do` and read after it as the caller's own; but the act it does may write it (a result handed back that way):
`take_temp` set `u11 = 0`, did `uses_r11`, and read `u11`. Both got their own `u11`, the result never arrived, and the
assembler built that way crashed. The rule now forgets, after `do X`, every name X or any act it does may write; with
that, nothing was lost. Some acts seemed to share more than they need; measured since (`tools/narrow.py`, which follows
each written value through the acts that do it), 6 names of 1,551 were not needed.

What phase 3 says: the reader's time was the rounding at every order for every symbol, not the model. The same model,
computed as what it is (a weighted sum), costs a third less; and the bits did not move.

What the steps say: exact steps now gain a few per cent each. Counted per symbol, the reader's work is spread over
mixing (about 530 steps, each with a division), following, its leans and its growth, and no one part is most of it.
Phase 2 is near where it levels off; phase 3 (a reading whose mixing costs only what each order saw) is where a large
change in time would come from, and phase L is where the errors of the last weeks would stop.

What phase 4 says. Switching parts off, on prose without sources (reading 3): following and its leans were 30 % of the
time, growth's lookups 5 % (six more of them, made to miss, cost that much), the rest the work done per entry a view
holds. Against expectation: remembering, while reading, where each symbol stands in its view (so that adding it need not
look) made the reader 5 % slower: two more stores on every entry read cost more than the short look they saved. It was
taken back. The steps left are each a few per cent; what remains is the work per entry, which a reading changes, not a
step.

## Next

Where B stands after these phases: on its own problems it leads where the problem is its structure's, and reading 3
costs 2.3 microseconds a symbol each way (xz packs at about 0.4, unpacks at about 0.01: B is still about 6 times slower
than xz to pack, and its receiver does the same work as its sender). What would move it next, in the same spirit:

- **the reading's remaining work** (phase 4, done: 2.82 to 2.34 microseconds a symbol): what is left is the work per
  entry of every view, which only a new reading would change;
- **code and mixed text carried alone** (phases 5 and 6, done: reading 5 is smaller than xz -9e on every text carried
  alone, the corpus's and six outside it);
- **the shares the migration made** (done, `tools/narrow.py`): of 1,551 names shared by 235 acts, 6 could be the act's
  own; the rest carry what acts take and give (an act has no other inputs or results), so they stay.

What phase 5 says. The account pointed away from where the plan had guessed (identifiers far apart, indentation: the
places were already right 74 % of the time, and choosing them better changed almost nothing) and toward the blend: it
weighed everything ever read alike. Letting what the message taught fade made every text that is not prose 4 to 9 %
smaller, and prose 3 %. B carries code, lists and prose alone in fewer bytes than xz -9e now, as it already did against
what both hold.

What phase 6 says. The orders were weighted wrongly by a constant, not by a lack of learning: SPEC 4 leaves the orders
below a view u/(N + u), as if they only caught symbols the view had not seen, where in a blend they also share out the
ones it has. Learning each class of view's share from the gradient of every symbol found the same thing slowly, and
added 0.16 % over the fixed rule while costing reading against a held text. The rule that is simpler to state won.

What phase 7 says. B's one lost case on its own ground was lost to its own later readings, each right where it was
measured and a little wrong where the message is a held text's continuation. The fix was not to undo them but to say
where they apply: near a held text the message is read as that text.

Step 6 of the original brief (two nodes meeting across two machines, each with its own store and key) is set aside for
later, by Abhijit's decision (2026-12-03). Every meeting so far has run on one machine.

What phase 8 says. The cost of a reading is the number of entries it touches a symbol; a binary reading lets a view with
many symbols answer each decision with one sum, which is what B's views are for. The gain in time is real but modest
(5 % on the whole, 21 % where views are dense), because what is left (finding views, following, and the few symbols of
the higher orders) is the same work in both; the gain in bytes on what B holds (2 % on the meeting) was not expected,
and came from counting a symbol two contributors hold twice.

| phase | what | result |
|---|---|---|
| 8 | reading 8 (`SPEC-reading8.md`): what is held read within the message's own (reading 7) or below all of it, the sender choosing per message and marking it | the frozen corpus the same bytes as reading 7; two B nodes meeting 59,494 to 57,808 bytes; the sender reads twice when something is held |
| L, narrowed | `tools/narrow.py`: a name an act shares is kept if the act reads it before writing it (a `do` may change it), or writes it and the value may be read after: by an act it does, or after it returns (followed through every call site, in order) | 6 of 1,551 shared names could be the act's own (in `freq`, `index_texts`, `step_follow`, `decode7`, `lean7`), taken off; every message the same to the byte (the frozen corpus, readings 1 to 8; B against C) |
| 8, faster | the sender's choice made from the structure (1 in 16 of the message's closures in a held text: within) instead of reading twice; a node keeps its reader's tables from one message to the next, and builds the held sources' sums once per opening | reading 8 2.89 to 2.33 microseconds a symbol, the corpus the same bytes; a meeting of 62 sources 2.95 to 1.24 s and 486 to 32 MB (its bytes 1.4 % more: the choice differs on a few mixed texts) |
| node, knowing | what a node takes and knows almost entirely (9 in 10 symbols) held as its remainder (`NAME.rm`: its base's names and the source read against them, reading 8), rebuilt when the node wakes and dropped when it rests; `drop` in the language (both compilers, a new fixed point); `bmeet STORE wake` | 17 sources in 4,770 bytes where their texts and counts were 428,693; an edited `reader.b` of 30,465 symbols in 206; woken, the same state and every source given exactly; B against C unchanged |
| node, texts only | a store at rest holds each source as its text (its counts made when the node wakes, checked against its name, dropped when it rests) or, known almost entirely and smaller so, as its remainder | a store of 53 sources 7,103,607 to 340,657 bytes at rest; waking counts them in 56 ms; meetings the same states, B against C unchanged |
| node, asked | `bmeet STORE ask QUERY` (`ask.b`): the query read on the structure against all held; standing at a place, one step ahead; standing anew, one step back; where it stands and what follows there | a held line stands where it is and gives the held text after it; words held nowhere depart; 0.6 s an answer on 52 texts; a node's remainders sharing a base opened once (0.85 to 0.30 s waking 12) |
| node, asked in parts | the answer is the query's parts (each stretch of 6 or more standing one after another, with where), what stands nowhere, and what follows where its end stands | two held lines from two files stand as those two parts and the second's text follows; a sentence of 73 symbols as 10 parts from 7 sources, 2 symbols nowhere |
| node, following | what follows a query: each next symbol from the place where all said so far stands longest (every place the last 4 symbols arrive at, chained; each walked back as far as it agrees); the place kept while none agrees longer, passes said | a query ending where a held text ends continues from the place that agrees longest with its end, in another source; every symbol held text; 0.35 s an answer on 52 texts |
| B alone | `bin/b`: compiler and assembler in one B program, the assembly in memory; the language runs programs (`run`, `start`, `wait`), makes directories (`dir`), drops them, waits (`pause`); `tests/self.b` checks everything `tests/self.sh` did, in B; `build.sh`, `tests/self.sh`, `bin/bcc`, `bin/bas` gone | B rebuilds itself to the same bytes; b makes exactly what bcc then bas made, on 42 programs; the whole self-check by B alone in 33 s; B against C unchanged |
| C built by B | `cb`: C preprocessed, parsed, typed and written in the B assembly; its library in B on Linux (exact doubles); B's compiler and assembler; B gains `sys`, `@W`, `view`, `call`, the assembly `CALLR` and `SET` of a code label; B's assembler's data grows as asked | the C kernel's vectors, `basm` and `b` built by B from their own source: every output, exit and file the same bytes as gcc's; the comparison suite and all four meetings pass with the B-built kernel in gcc's place |
