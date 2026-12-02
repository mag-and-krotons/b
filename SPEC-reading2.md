# B: reading 2

Reading 2 is a second way to read a message against a state (SPEC section 4). Everything not said here is as SPEC
says for reading 1: the frequencies (4), growth (4.2), the coding (5), the meeting (7). Reading 2 changes only how the
reader follows places in what it holds, and how the messages and the meeting say which reading was used. It is
defined so that another implementation can match it to the byte; `reader.b` is the reference (with `fshort = 3`,
`ftwo = 1`).

## 1. The long place

As SPEC 4.1 (CLOSE = 12, the message's own index first, then the sources in ascending order of name), with two
differences.

**A short place when no long one is found.** Let `h3(p)` be FNV of the 3 bytes ending just before p. As the message
passes, after symbol t (once t + 1 >= 3), the **short index** records `h3(t+1) -> t+1`, replacing any earlier entry for
the same hash (the most recent place). After step 6 of SPEC 4.1, if L = 0 and t + 1 >= 3: look up `h3(t+1)` in the short
index (before recording the current place); if a place q is found and the 3 bytes before q equal the 3 bytes before
t + 1, follow the message itself: text = m, p = q, L = 3. Then record `h3(t+1) -> t+1`. If the followed text is the
message, its limit is t + 1 (as SPEC 4.1, step 5, now applied after this step).

**The lean's length bucket** is `bucket = min(7, (L - 3) / 4)` (reading 1: `(L - 12) / 4`).

## 2. The second place

The reader also holds a second place `(p2, L2)`, with its own statistics `hit2[64]`, `tried2[64]` and its own last
bucket `at2`, all starting at zero, and `last[256]`, the place after where each symbol was last read (0: never).

**Its lean.** After the long place's lean (SPEC 4.1, "the lean", with section 1's bucket), and only if the long place is
not following a held text (that is: unless L > 0, p < limit and the followed text is a source's), the second place is
consulted: if L2 > 0 and p2 < t, it leans exactly as SPEC 4.1's lean, on the frequencies as the first lean left them,
with y = m[p2], `bucket = min(7, (L2 - 1) / 4)`, `hit2`, `tried2`, and `at2` taking the place of `at`.

**Its step.** After symbol t has been coded (or decoded), after growth (4.2) and after the long place's step (SPEC 4.1
and section 1 above):

1. If the second place was consulted for symbol t, and L2 > 0 and p2 < t: let `ok = (m[p2] = m[t])`; `tried2[at2] += 1`;
   if ok, `hit2[at2] += 1`.
2. If ok: p2 += 1, and L2 += 1 if L2 < 1000. Otherwise: L2 = 0; if `last[m[t]] != 0`, then p2 = `last[m[t]]`, L2 = 1.
3. `last[m[t]] = t + 1`.

The order for each symbol is: frequencies (4); the long place's lean; the second place's lean; coding; growth (4.2);
the long place's step; the second place's step.

## 3. Saying which reading was used

**A message** (SPEC 5) read with reading 2 has `grow + 2` in its third byte (3 with growth on). A reader of reading 1
refuses it, as a reader of reading 2 refuses a message read with reading 1.

**The meeting** (SPEC 7). A node that reads reading 2 writes the value 2 in the last byte (byte 95) of the address in
its greeting; the address itself is at most 95 bytes and ends with a zero byte before it. A node of reading 1 writes 0
there, and reads the address as text ending at its first zero byte, so it neither sees nor is disturbed by the mark.
If both greetings carry the mark, each source given in the exchange (7, step 4) is read with reading 2; otherwise with
reading 1.
