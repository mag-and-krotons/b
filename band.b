; band: the structure, as B's own acts. A position is a place (n mod 3) and a quarter (n mod 4); together they close at
; 12. A twist is a twelfth of a turn, zeta, held exactly as four whole numbers over 1, zeta, zeta^2, zeta^3, with
; zeta^4 = zeta^2 - 1: the third (zeta^4) carries the place, the quarter (zeta^3) carries the quarter. A walk turns each
; of its steps by its own twist and sums them; what does not come back is its remainder.
;
;   bpos     bn -> bp, bq                  the position of n: (n mod 3, n mod 4)
;   bnum     bp, bq -> bn                  the one n in 0 .. 11 with that position
;   btake    bn, bm -> bn                  n with m taken away: n and the rest of m's lap (no going below)
;   bturn    z0 z1 z2 z3 -> times zeta
;   bstep    z0..z3, bv, bd -> w0..w3      the walk's sum w, plus bv turned by zeta^bd
;   bwalk    W[0 .. bk) -> w0..w3          a walk's remainder: W[d] turned by zeta^(d + 1), summed
;   bhome    w0..w3 -> bz                  1 if the remainder is zero: the walk came back

whole W u64        ; a walk's steps (signed values, in two's complement)

act bpos {
  shares bn bp bq
  bp = bn % 3
  bq = bn % 4
}

act bnum {  ; the one n in 0 .. 11: walk the band until both agree
  shares bn bp bq
  bn = 0
  walk { close when bn % 3 == bp and bn % 4 == bq  bn += 1 }
}

act btake {  ; n - m as n + (12 - m mod 12), mod 12: taking away by adding the rest of the lap
  shares bm bn
  bn = (bn + 12 - bm % 12) % 12
}

act bturn {  ; times zeta: each coordinate moves up one; zeta^4 comes back as zeta^2 - 1
  shares z0 z1 z2 z3
  t3 = z3
  z3 = z2
  z2 = z1 + t3
  z1 = z0
  z0 = 0 - t3
}

act bstep {  ; w += bv * zeta^bd
  shares bd bv w0 w1 w2 w3 z0 z1 z2 z3
  z0 = bv
  z1 = 0
  z2 = 0
  z3 = 0
  walk j from 0 to bd % 12 { do bturn }
  w0 += z0
  w1 += z1
  w2 += z2
  w3 += z3
}

act bwalk {  ; the remainder of the walk W[0 .. bk): the d-th step turned by zeta^(d + 1)
  shares bd bk bv w0 w1 w2 w3
  w0 = 0
  w1 = 0
  w2 = 0
  w3 = 0
  walk d from 0 to bk {
    bv = W[d]
    bd = d + 1
    do bstep
  }
}

act bhome {
  shares bz w0 w1 w2 w3
  bz = 0
  when w0 == 0 and w1 == 0 and w2 == 0 and w3 == 0 { bz = 1 }
}
