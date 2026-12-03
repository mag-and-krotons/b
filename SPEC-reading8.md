# B: reading 8

Reading 8 is reading 7 (`SPEC-reading7.md`) with a second place for what is held, and the sender choosing between the
two for each message. It is defined to the integer; `reader7.b` and `coder.b` are the reference (`freq7`, `encode8`).

## 1. Two places for what is held

**Within** (reading 7): at each order, every held source's view and the message's own growth are one contributor set,
their counts summed (`SPEC-reading7.md`, section 1).

**Below**: every view is its own slot of the blend. The slots are, in the order the weights are taken (the first takes
its share first): the message's own views from the highest order down, then the held sources' views from the highest
order down, at each order the sources in ascending order of name (as the long place looks for them). For each slot,
N and u are its own view's; the weights are reading 7's chain taken over the slots in that order,

    E = 2^40;  for each slot s in that order, if N_s > 0:  W_s = floor(E / (N_s + 2 u_s)),  E = floor(E * 2 u_s / (N_s + 2 u_s))
    base = floor(E / 256)

and everything after (masses, the favourite: the largest entry of the first slot in that order that has one; the
leans; the 8 decisions) is reading 7's, over slots instead of orders.

## 2. The sender's choice

The sender chooses before reading, from the structure: if anything is held (a source with any view) and the message
has at least 12 symbols, it counts the message's closures (each run of 12 symbols ending at t, for t = 12 .. n) that
stand in a held text, at the place the held texts' closure index records for them (SPEC 4.1, the sources in ascending
order of name); within if at least 1 in 16 do (16 found >= n - 11), else below. Nothing held: within. The third byte is
`grow + 14`, plus 64 when below. The receiver reads it as marked. The meeting: a node of reading 8 writes 8 in the last byte of its address; the
exchange is read with the highest reading both greetings carry; each source given is marked by itself.

## 3. Why

A held text in the message's own language says what follows where the message has been, and summed with the message's
own counts it carries it (half the text held: 59,187 bytes within, 62,529 below). A held text that is not the
message's own language but is built the same way says something about every symbol, but less than the message's own:
summed in, its counts outweigh the message's and make it larger; below, it makes it smaller. Neither place is right for
both, and which the message needs is known only by reading it.

## 4. What it gives

The frozen corpus: the same bytes as reading 7 (every case there is within). Two B nodes meeting: 57,808 bytes against
59,494. The choice costs one pass over the message's closures (half: 1.77 s against reading 7's 1.63). Measured before
this rule, on the cases above: within-better messages had 15 to 98 % of their closures in what is held, below-better
0.4 to 3 %. An earlier rule read the message both ways and kept the smaller: the same choices on every case measured
here, at twice the sender's time.
