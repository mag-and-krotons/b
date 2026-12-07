; read: the walk at x resolved at the centre of its half turn. L(x) = isqrt(x) - sum over b >= 2 of L(x/b), and the
; b fall on both sides of the centre: b <= isqrt(x) reads the walk above the centre (at x/b), b > isqrt(x) reads it
; below the centre, at each q < isqrt(x) as often as x/b lands on q. The steps from closure alone, as in closure.b.
whole ST u64
whole DS u64
whole LW u64
X = 100000000
make ST X + 1
make DS X + 1
make LW X + 1
r = 1
walk n from 1 to X + 1 {
  sq = 0
  when r * r == n { sq = 1  r += 1 }
  ST[n] = sq - DS[n]
  m = 2 * n
  walk { close when m > X  DS[m] += ST[n]  m += n }
  LW[n] = LW[n - 1] + ST[n]
}
act sv {  ; v with its side
  shares v
  when v >> 63 == 1 { say "-", 0 - v } else { say v }
}
x = 100
walk {
  close when x > X
  c = 0
  walk { close when (c + 1) * (c + 1) > x  c += 1 }
  ; above the centre: b = 2 .. c
  ab = 0
  walk b from 2 to c + 1 { ab += LW[x / b] }
  ; below the centre: b = c + 1 .. x, grouped by q = x/b < ... each q as often as it lands
  be = 0
  b = c + 1
  walk {
    close when b > x
    q = x / b
    b2 = x / q
    be += LW[q] * (b2 - b + 1)
    b = b2 + 1
  }
  say "x ", x, "   centre ", c, "   above the centre "  v = ab  do sv
  say "   below the centre "  v = be  do sv
  say "   L(x) = centre - above - below = "  v = c - ab - be  do sv
  say "   (walk: "  v = LW[x]  do sv  say ")\n"
  x = x * 10
}
