; count: the kernel's counts (SPEC section 2), in B.
;   count TEXT OUT.cnt     writes the counts of TEXT as the .cnt file and says the source's name
;
; For order a, the view at t is the a symbols before it, and the entry is (view, s[t]). Ordered as the file orders them,
; key then symbol, that is the a+1 symbols s[t-a..t] read as a word. So order a is order a-1 refined by one more
; symbol: every order is a walk that only adds to the one before it. Each position p (the start of its word) is placed
; by two stable counting passes, first by the symbol at p+a, then by its word of order a-1 (its group). No comparisons,
; nothing sorted twice; a key is written where the group changes, an entry where the group or the symbol changes, and
; the entry a position lands in is its group for the next order.

whole s u8          ; the text
whole P u32         ; positions, in the order of their words
whole Q u32         ; positions, ordered by the symbol that ends their word
whole G u32         ; G[p]: the group (word of the order before) that p is in
whole H u32         ; the groups for the next order
whole N u32         ; counters for the passes
whole TK u64        ; this order's table: keys, offsets, symbols, counts
whole TO u32
whole TS u8
whole TC u32
whole out u8        ; the file

take s from arg 1
n = #s
make P n + 1
make Q n + 1
make G n + 1
make H n + 1
make N n + 257
make TK n + 1
make TO n + 2
make TS n + 1
make TC n + 1
make out 112 + 6 * (17 * n + 24)

out.8[0] = 0x0031544e554f4342      ; "BCOUNT1\0"
out.4[8] = 6
pos = 112
h = 1469598103934665603             ; B's starting value
groups = 1                          ; before order 0, every position is in one group

walk a from 0 to 6 {
  L = 0
  when n > a { L = n - a }

  ; by the symbol that ends the word
  walk c from 0 to 257 { N[c] = 0 }
  walk p from 0 to L { N[s[p + a] + 1] += 1 }
  walk c from 1 to 257 { N[c] += N[c - 1] }
  walk p from 0 to L { x = s[p + a]  Q[N[x]] = p  N[x] += 1 }

  ; then, keeping that order, by the group: the word of the order before
  walk c from 0 to groups + 1 { N[c] = 0 }
  walk i from 0 to L { N[G[Q[i]] + 1] += 1 }
  walk c from 1 to groups + 1 { N[c] += N[c - 1] }
  walk i from 0 to L { p = Q[i]  g = G[p]  P[N[g]] = p  N[g] += 1 }

  ; the table
  nk = 0
  m = 0
  lg = 0
  lx = 0
  walk i from 0 to L {
    p = P[i]
    g = G[p]
    x = s[p + a]
    when i == 0 or g != lg {
      k = a << 56
      walk d from 1 to a + 1 { k = k | (s[p + a - d] << (8 * (d - 1))) }
      TK[nk] = k
      TO[nk] = m
      nk += 1
      TS[m] = x
      TC[m] = 0
      m += 1
    } else when x != lx {
      TS[m] = x
      TC[m] = 0
      m += 1
    }
    TC[m - 1] += 1
    H[p] = m - 1
    lg = g
    lx = x
  }
  TO[nk] = m
  swap G H
  groups = m

  ; into the file: K, C, O, S, then zeroes up to a multiple of 8
  out.8[16 + 16 * a] = nk
  out.8[24 + 16 * a] = m
  kp = pos
  walk j from 0 to nk { out.8[pos] = TK[j]  pos += 8 }
  cp = pos
  walk j from 0 to m { out.4[pos] = TC[j]  pos += 4 }
  op = pos
  walk j from 0 to nk + 1 { out.4[pos] = TO[j]  pos += 4 }
  sp = pos
  walk j from 0 to m { out[pos] = TS[j]  pos += 1 }
  pos += (8 - (pos - kp) % 8) % 8

  ; the name: n, m, K, O, S, C
  walk j from 16 + 16 * a to 32 + 16 * a { h = (h ^ out[j]) * 1099511628211 }
  walk j from kp to cp { h = (h ^ out[j]) * 1099511628211 }
  walk j from op to sp { h = (h ^ out[j]) * 1099511628211 }
  walk j from sp to sp + m { h = (h ^ out[j]) * 1099511628211 }
  walk j from cp to op { h = (h ^ out[j]) * 1099511628211 }
}

give out pos to arg 2
say hex h 16, "\n"
