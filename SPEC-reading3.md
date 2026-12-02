# B: reading 3

Reading 3 is reading 2 (`SPEC-reading2.md`: its two places, its leans, its steps) with one change: how the
frequencies for the next symbol are found (SPEC section 4). It is the same blend of orders, unrolled: each order's
counts weighted once, and every symbol no order saw sharing one frequency. It is defined to the integer, so that
another implementation can match it; `reader.b` is the reference (`freq3`).

## 1. The frequencies for symbol t

For each order a = 0 .. min(5, t), with the view k = key(a, t) over the message (SPEC 1):

    c_a[x] = the sum over sources of the count of (k, x)  +  the growth count of (k, x)      (SPEC 4, 4.2)
    N_a = the sum of c_a[x];   u_a = the number of x with c_a[x] > 0

The weights, from the highest order down, in units of 2^40:

    E = 2^40
    for a = min(5, t) down to 0:
        if N_a = 0:  W_a = 0
        else:        W_a = floor(E / (N_a + u_a));   E = floor(E * u_a / (N_a + u_a))
    base = floor(E / 256)

The frequencies (R = 2^20 - 256):

    P[x] = base + the sum over a of W_a * c_a[x]
    F[x] = 1 + floor(P[x] * R / 2^40)

Every x with c_a[x] = 0 for every a has F[x] = 1 + floor(base * R / 2^40): one value. The products stay below 2^64:
W_a * c_a[x] <= E <= 2^40, so P[x] <= 2^40 (about), and P[x] * R < 2^61. The sum of F is at most 2^20.

What it is: in SPEC 4 each order sets `F[x] = 1 + floor((c[x] S + u F[x]) (2^20 - 256) / ((N + u) S))`: the order's
counts, and the orders before it scaled by the order's share left over, `u / (N + u)`. Applied for every order, that is
`p[x] = sum over a of c_a[x] / (N_a + u_a) * (the shares left over by every order above a) + (all the shares) / 256`,
which is P above. Reading 1 rounds after every order, for every symbol touched so far (about 530 divisions a symbol on
prose); reading 3 rounds once, and divides twice an order.

## 2. Saying which reading was used

A message read with reading 3 has `grow + 4` in its third byte (5 with growth on); a reader of another reading refuses
it. The meeting: a node of reading 3 writes 3 in the last byte of its address (SPEC-reading2.md, section 3); if both
greetings carry 3, the exchange is read with reading 3; if both carry 2 or more, with reading 2; else with reading 1.
