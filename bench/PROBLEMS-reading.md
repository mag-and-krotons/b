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
