# B: reading 7

Reading 7 is reading 6 (`SPEC-reading6.md`, and through it readings 2 to 5) read **as 8 binary decisions a symbol**,
lowest bit first. The blend of orders is the same in kind; what changes is that nothing needs the frequency of every
symbol: each decision needs only the mass of the half of the remaining symbols where the next bit is 0. A view that
holds many symbols keeps a sum for every such half, so its mass at a decision is one number, not a pass over its
entries; the receiver no longer searches 256 symbols. It is defined to the integer; `reader7.b` and `coder.b` are the
reference (`freq7`, `lean7`, `root7`, `node7`, `encode7`, `decode7`).

## 1. Each order's counts and weights

For symbol t and each order a = 0 .. min(5, t) (SPEC 1's views), the order's **contributors** are each held source's
view (SPEC 4) and growth's view (4.2, with readings 4 and 6's fading), each one that exists. Then

    c_a[x] = the sum over contributors of their count of x
    N_a    = the sum of c_a[x]
    u_a    = the sum over contributors of how many symbols each has seen     (a symbol two hold is counted twice)

The weights, from the highest order down, in units of 2^40 (as reading 5, with u_a as here):

    E = 2^40
    for a = min(5, t) down to 0:
        if N_a = 0:  W_a = 0
        else:        W_a = floor(E / (N_a + 2 u_a));   E = floor(E * 2 u_a / (N_a + 2 u_a))
    base = floor(E / 256)

The **mass** of a set S of symbols is `M(S) = base * |S| + sum over a of W_a * (sum over x in S of c_a[x])`, and its mass
in 2^31 units `m(S) = floor(M(S) / 2^9)`.

## 2. The leans, on masses

The long place's symbol y1 (when it follows: L > 0, p < limit) and the second place's y2 (L2 > 0, p2 < t) are as in
reading 6. With `mt = m(all)` and `my = m({y})`:

**The favourite** is, at the highest order with u_a > 0, the contributor entry with the largest count (each
contributor's entries apart, not summed), the smallest symbol on ties; 0 if no order has any.

**The long place's lean** is SPEC 4.1's, with `wy = floor(my1 * R / mt)` (R = 2^20 - 256), `band = min(3, floor(4 wy / R))`,
`bucket = min(7, (L - 3) / 4)`, `ag = 1` if the favourite is y1, `at = (2 bucket + ag) * 4 + band`,
`W = floor(R * (hit[at] + 1) / (tried[at] + 2))`. It leans if W > wy, with

    Ly = floor(W * 2^31 / R),   O = 2^31 - Ly,   mo = mt - my1
    T1(m, in) = floor(max(0, m - in * my1) * O / mo) + in * Ly          (the first term 0 if mo = 0)

where `in` is 1 if y1 is in the set whose mass m is. The whole after it: `T1(mt, 1)`.

**The second place's lean** is consulted as in reading 6 (not while the long place follows a held text, nor within 24
symbols of it). Its symbol's mass and the total are taken after the first lean (`T1(my2, [y2 = y1])` and `T1(mt, 1)`, or
unchanged if the first did not lean); its favourite is y1 if the first leaned, else the favourite above; `bucket =
min(7, (L2 - 1) / 4)`; `hit2`, `tried2`; it leans by the same rule, with T2 defined as T1 from its own Ly, O, mo, my2.

## 3. The 8 decisions

Start with the whole: `mv = mt`, `m1v = T1(mt, 1)` (or mt), `m2v = T2(m1v, 1)` (or m1v). For b = 0 .. 7: the node is the
symbols that agree with the symbol being read on bits 0 .. b - 1; its half H0 those of them with bit b = 0. Then

    m0  = min(mv,  m(H0))
    m10 = min(m1v, T1(m0, [y1 in H0]))          (m0 if the first place does not lean)
    m20 = min(m2v, T2(m10, [y2 in H0]))         (m10 if the second does not lean)
    f0  = min(65535, max(1, floor(m20 * 2^16 / m2v)))      (32768 if m2v = 0)

Bit b is coded (SPEC 5's coder, with a total of 2^16) as `[0, f0)` if it is 0 and `[f0, 2^16)` if it is 1:
`high = low + floor(r * (cl + f) / 2^16) - 1`, `low = low + floor(r * cl / 2^16)`, then SPEC 5's settling. The node moves to
the half read: if 0, `mv, m1v, m2v = m0, m10, m20`; if 1, each less those. The receiver decodes bit b from
`count = floor(((v - low + 1) * 2^16 - 1) / r)`: 1 if count >= f0.

The order for each symbol is reading 6's, with frequencies, the leans and coding replaced by sections 1 to 3.

## 4. What a reader keeps to do it cheaply (not part of the definition)

Growth's views at orders 0 and 1, and every source view of more than 16 symbols, keep a sum for every node of the 8
decisions (`GT`, heap-ordered on the symbol's bits, lowest first): their mass at a decision is one number. Other views'
entries are split at each decision without a branch on the bit. Growth's dense views also keep where each symbol's
entry stands. None of this changes a bit: the same messages came out with and without the sums.

## 5. Saying which reading was used

A message read with reading 7 has `grow + 12` in its third byte (13 with growth on). The meeting: a node of reading 7
writes 7 in the last byte of its address; the exchange is read with the highest reading both greetings carry.

## 6. What it gives

Against reading 6 (bytes; time there and back, microseconds a symbol on the whole frozen corpus):

| | reading 6 | reading 7 |
|---|---|---|
| english / code / store / words, nothing held | 135707 / 62007 / 48957 / 98477 | 135575 / 61876 / 48873 / 98516 |
| half (against a 1 MB held text) | 60200 | 59187 |
| 500 KB of prose apart from the held text, against it | 123372 | 122454 |
| code-edited against code (corpus / the problems' 300 KB) | 1039 / 1154 | 1049 / 1154 |
| two B nodes meeting (bytes both ways) | 60868 | 59494 |
| time | 2.42 | 2.29 |

Faster on the store (21 %), half (11 %), prose and the edited code; 10 % slower on the sorted word list. Tried and not
kept: deciding the highest bit first (text's symbols share their high bits, so the lists barely split: 1.57 s against
1.49 for prose); a branch on the bit in the split (1.49 against 1.33); u_a as the largest contributor's count instead
of the sum (worse on every held case).
