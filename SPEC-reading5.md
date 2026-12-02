# B: reading 5

Reading 5 is reading 4 (`SPEC-reading4.md`) with one change in how the orders are weighted (`SPEC-reading3.md`,
section 1): **each symbol a view has seen counts twice in the share that view leaves to the orders below it.** It is
defined to the integer; `reader.b` is the reference (`freq3`).

## 1. The weights

As in `SPEC-reading3.md`, section 1, from the highest order down, in units of 2^40, with N_a and u_a as there:

    E = 2^40
    for a = min(5, t) down to 0:
        if N_a = 0:  W_a = 0
        else:        W_a = floor(E / (N_a + 2 u_a));   E = floor(E * 2 u_a / (N_a + 2 u_a))
    base = floor(E / 256)

Everything else (P, F, the leans, the places, the fading of reading 4) is unchanged. The products stay below 2^64:
E * 2 u_a <= 2^41 * 256.

## 2. Why, and what was measured

A view's share left to the orders below, u/(N + u), is SPEC 4's estimate of how often the view meets a symbol it has
not seen. In a blend the orders below do more than catch new symbols: they also share the mass among the symbols the
view has seen. Measured on the frozen corpus and on six 400 KB texts it does not hold (C headers, Python's library,
manual pages, licence texts, more of the word list, more prose), in total bytes:

| the share left below | corpus and the six texts | half (against a held text) |
|---|---|---|
| u / (N + u) (reading 4) | 827423 | 62454 |
| learned: what the view met that it had not seen | far larger (code 74882 against 64414) | |
| learned: moved by each symbol's gradient, starting from 1.41 u / (N + u) | 801215 | 61023 |
| 1.41 u / (N + u), fixed | 803875 | 60731 |
| 2u / (N + 2u) (reading 5) | 802485 | 60220 |
| 5u / (2N + 5u) | 802387 | 59702 |
| 3u / (N + 3u) | 805179 | 59369 |

Learning the weights from what each order did lately gave 0.16 % over the fixed rule, and was worse against a held
text; the fixed rule is taken. Between 2 and 5/2 the totals are level; higher values favour reading against what is
held and cost text carried alone. 2 is the simplest point on the level.

## 3. Saying which reading was used

A message read with reading 5 has `grow + 8` in its third byte (9 with growth on); a reader of another reading refuses
it. The meeting: a node of reading 5 writes 5 in the last byte of its address (`SPEC-reading2.md`, section 3); the
exchange is read with the highest reading both greetings carry: 5, 4, 3, 2, or else reading 1.

## 4. What it gives

On the frozen corpus (`bench/reader.sh`; bytes):

| text | reading 4 | reading 5 | xz -9e |
|---|---|---|---|
| code | 64414 | 62169 | 65036 |
| store (mixed texts) | 51027 | 49049 | 50424 |
| words (a sorted list) | 103189 | 98490 | 108892 |
| english (prose) | 138234 | 135758 | 156116 |
| half (against a held text) | 62454 | 60220 | |
| code-edited (against its original) | 1103 | 1102 | |

The same time as reading 4 (2.45 microseconds a symbol, there and back).
