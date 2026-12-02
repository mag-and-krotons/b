# B on its own problems

Each problem is solved by B in its own way and by established tools (written in C) in theirs; every result came
back exactly (each tool's own round trip). Sizes in bytes; bits per symbol (bps) = 8 x bytes / symbols; times in
seconds (one run). Machine: AMD Ryzen 7 4800H with Radeon Graphics.

## 1. Carrying a text: only the remainder travels

B reads the text against nothing held (`send`, growing as it reads, following what it has read). B 1 is reading 1
(SPEC 4: follows after 12 symbols, what C nodes read); B 7 is reading 7 (`send7`, what two B nodes read: SPEC-reading2 to
SPEC-reading7).

| text | symbols | B 1 | B 7 | gzip -9 | bzip2 -9 | xz -9e | zstd -19 | B 7 time (there / back) | xz time (there / back) |
|---|---|---|---|---|---|---|---|---|---|
| english | 2000000 | 556991 (2.228) | **539214** (2.157) | 749421 (2.998) | 587997 (2.352) | 605264 (2.421) | 615359 (2.461) | 4.68 / 4.70 | 0.85 / 0.03 |
| code | 324258 | 79953 (1.973) | **69081** (1.704) | 85070 (2.099) | 77795 (1.919) | 72424 (1.787) | 75419 (1.861) | 0.66 / 0.65 | 0.11 / 0.01 |
| store | 341416 | 55526 (1.301) | **48873** (1.145) | 108680 (2.547) | 62685 (1.469) | 50424 (1.182) | 52522 (1.231) | 0.67 / 0.68 | 0.10 / 0.00 |
| words | 985084 | 353221 (2.869) | **194025** (1.576) | 269905 (2.192) | 352800 (2.865) | 214984 (1.746) | 232126 (1.885) | 1.93 / 2.15 | 0.34 / 0.02 |

## 2. Carrying a text against what both already hold

B reads the text against a state of sources it holds with their texts (`ssend`): it finds by itself where the
text stands in them and follows. zstd is told which file to read against (`--patch-from`); for xz and zstd -19
`--long`, the cost of the text given the state is what (state + text) costs more than the state alone.

| text | held | symbols | B 1 | B 7 | zstd --patch-from | xz -9e: (held + text) - held | zstd --long: (held + text) - held |
|---|---|---|---|---|---|---|---|
| 2 MB, half in what is held | held | 2000000 | 253560 (1.014) | **239705** (0.959) | 286838 (1.147) | 281932 (1.128) | 286612 (1.146) |
| 2 MB, none in what is held | held | 2000000 | 502401 (2.010) | **476247** (1.905) | 568236 (2.273) | 559448 (2.238) | 567813 (2.271) |
| the code, a line changed every 40 | code | 319347 | 1247 (0.031) | **1242** (0.031) | 1290 (0.032) | 1548 (0.039) | 1248 (0.031) |

## 3. Two holders becoming one state

Two stores; afterwards each must hold what both held. B: one meeting (greeting, proof, and every source the other
lacks as remainder against what both hold), the bytes each side wrote, greeting and proof included; two B nodes
read the exchange with reading 7. rsync -az, run both ways: the bytes it sent and received. B never sends counts
(the receiver counts the text and checks it gives the name), so the fair rsync moves only the texts.

| the two stores | B meeting | rsync -az, texts only | rsync -az, texts and counts |
|---|---|---|---|
| 30 and 44 of the store's 68 sources, 6 in common | **59494** | 81258 | 1826262 |
| 20 sources / the same 20 and an edited copy of each (new names) | **2159** | 34682 | 863481 |

## 4. Counting a source

| text | symbols | B count | C kernel (b count) | the same .cnt |
|---|---|---|---|---|
| english | 2000000 | **0.46** | 1.91 | yes |
| held | 5000000 | **1.27** | 5.17 | yes |

## What it says

B 7 is reading 7, what two B nodes read now (`SPEC-reading2.md` to `SPEC-reading7.md`: two places, what the message
taught fading, the orders below a view given twice the share SPEC 4 gives them, a held text's continuation read as that
text, and every symbol read as 8 binary decisions). B 1 is SPEC 4, what C nodes read.

**Carried alone, B is the smallest on every text here**: prose 2.157 bits per symbol (bzip2 2.352, xz 2.421), code
1.704 (xz 1.787), the store's mixed texts 1.145 (xz 1.182), a sorted word list 1.576 (xz 1.746). What closed the gap on
the last three was the account of where the bits went (`bench/account.b`), not a borrowed method.

**Against what both hold, B is the smallest on every case, without being told where to look**: half the text in the
state 0.959 bits per symbol (xz 1.128, zstd `--patch-from` 1.147, told which file); none of it there 1.905 (xz 2.238);
the code with a line changed every 40, 1,242 bytes (reading 1 1,247, zstd `--long` 1,248: here the three are close).

**Two holders becoming one state: fewer bytes than rsync**, greeting and proof included, against rsync moving only the
texts (59,494 against 81,258), and 16 times fewer for edited copies (2,159 against 34,682): rsync can use only a file of
the same name on the other side; B reads each source the other lacks against everything both hold.

**Counting: about 4 times faster than the C kernel**, the same bytes.

**Time: B is still slow.** Reading 7 takes about 2.3 microseconds a symbol each way on prose (4.7 s for 2 MB, where
xz takes 0.85 s to pack and 0.03 s to unpack): 5.5 times xz to pack, and B's receiver does the same work as its sender.
It was 7 microseconds before phases 2, 3, 4 and 8.

## The reader's reach: reading 2

Reading 1 (SPEC 4, what C nodes read) follows a place only after 12 symbols have repeated there. Reading 2 holds two
places, each moved by every symbol read:

- **the long place**: the longest place first, as reading 1 (12 symbols, in the message, then in what is held), and when
  none is found, the most recent place where the last 3 symbols stood;
- **a second place**: after where the symbol just read was last read. After a line's end that is the start of the line
  before, which is where a sorted list or indented code repeats. It leans too, as far as its own record of hits says,
  unless the long place is following a held text (there it only disagreed with a better place).

Measured on 500 KB of prose, the code, the store's texts, 500 KB of the word list, 500 KB half in a 1 MB held text and
the edited code against the original (bytes, reading 1, the long place alone, reading 2): prose 143,813 / 142,321 /
142,429; code 69,713 / 69,839 / 68,680; the store 55,526 / 55,230 / 55,289; the word list 174,232 / 145,365 / 113,284
(xz 108,892); half held 64,126 / 62,848 / 63,105; the edited code 1,069 / 1,075 / 1,084.

Its messages say which reading they were read with; a reader of the other refuses them. Two B nodes meeting read their
exchange with reading 2 (each says so in the last byte of its address, which a C node reads as 0 and never shows); a B
node meeting a C node reads with reading 1, the bytes of SPEC 4 exactly.

Tried and not kept (`rsend`, `rreceive` take the settings): deeper orders (6 and 7 symbols back) made every text larger,
3.7 % and 7.7 % (SPEC 4 lets a deep order with few counts override the shallower ones); following after 3 symbols alone
made the edited code twice as large; holding a place through a miss made texts larger; the second place leaning only
when the long place is silent lost the list's gain (the long place is rarely silent); only the more trusted of the two
leaning lost a third of it (both places know something); a more sceptical start for the second place changed nothing.
