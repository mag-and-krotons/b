; entangle.b: one construction on the band, read by two observers half a lap apart (zeta^6), and what parts carrying
; their own values give instead. The reading itself is forced (section 0b: unknowns solved by whole numbers and their
; fractions). Numbers in Q(sqrt 3) are held exactly as (p + q sqrt3)/d with whole p, q, d; decimals are printed only
; beside them, from floor(sqrt(3) * 10^6) taken by whole numbers. Everything below is exact or from a fixed seed, so
; the output is the same every run (examples/entangle.expected).
use "../band.b"

whole EP u64
whole EQ u64
whole CA u64
whole CB u64
whole SA u64
whole SB u64
whole CN u64
whole MN u64
whole MD u64
whole PV u64
whole PR u64
whole CO u64
whole FCn u64
whole FCd u64
whole FTn u64
whole FTd u64
whole FKn u64
whole FKd u64
whole FLn u64
whole FLd u64
make EP 144
make EQ 144
make CA 12
make CB 12
make SA 12
make SB 12
make CN 144
make MN 128
make MD 128
make PV 8
make PR 8
make CO 48
make FCn 4
make FCd 4
make FTn 4
make FTd 4
make FKn 12
make FKd 12
make FLn 12
make FLd 12

act gcd {
  shares gx gy gg
  local a b t
  a = gx  b = gy
  walk { close when b == 0  t = a % b  a = b  b = t }
  gg = a
}
act red {  ; wn/wd in lowest terms, the side on wn
  shares wn wd gx gy gg
  local ngv m
  ngv = 0
  m = wn
  when wn >= 0x8000000000000000 { ngv = 1  m = 0 - wn }
  when m == 0 { wd = 1 } else {
    gx = m  gy = wd  do gcd
    m = m / gg  wd = wd / gg
  }
  when ngv == 1 { wn = 0 - m } else { wn = m }
}
act radd {  ; w = x + y
  shares xn xd yn yd wn wd
  wn = xn * yd + yn * xd
  wd = xd * yd
  do red
}
act rmul {  ; w = x * y
  shares xn xd yn yd wn wd
  wn = xn * yn
  wd = xd * yd
  do red
}
act sayw {
  shares wn wd v
  v = wn  do sv
  when wd != 1 { say "/", wd }
}
act showrows {  ; the rows of MN/MD: nr rows of nc columns, a bar before column nk
  shares nr nc nk wn wd
  walk r from 0 to nr {
    say "    "
    walk c from 0 to nc {
      when c == nk { say "| " }
      wn = MN[r * nc + c]  wd = MD[r * nc + c]  do sayw  say " "
    }
    say "\n"
  }
}
act rref {  ; the rows of MN/MD reduced by whole numbers and their fractions, pivots in the first nk columns
  shares nr nc nk nrank wn wd xn xd yn yd
  local row col pr r c tn td pn pd fn fd
  row = 0
  walk col from 0 to nk {
    pr = nr
    walk r from row to nr { when pr == nr and MN[r * nc + col] != 0 { pr = r } }
    when pr < nr {
      walk c from 0 to nc {
        tn = MN[pr * nc + c]  td = MD[pr * nc + c]
        MN[pr * nc + c] = MN[row * nc + c]  MD[pr * nc + c] = MD[row * nc + c]
        MN[row * nc + c] = tn  MD[row * nc + c] = td
      }
      pn = MN[row * nc + col]  pd = MD[row * nc + col]
      yn = pd  yd = pn
      when pn >= 0x8000000000000000 { yn = 0 - pd  yd = 0 - pn }
      walk c from 0 to nc {
        xn = MN[row * nc + c]  xd = MD[row * nc + c]  do rmul
        MN[row * nc + c] = wn  MD[row * nc + c] = wd
      }
      walk r from 0 to nr {
        when r != row {
          fn = MN[r * nc + col]  fd = MD[r * nc + col]
          when fn != 0 {
            walk c from 0 to nc {
              xn = fn  xd = fd  yn = MN[row * nc + c]  yd = MD[row * nc + c]  do rmul
              yn = 0 - wn  yd = wd  xn = MN[r * nc + c]  xd = MD[r * nc + c]  do radd
              MN[r * nc + c] = wn  MD[r * nc + c] = wd
            }
          }
        }
      }
      PV[col] = 1  PR[col] = row
      row += 1
    }
  }
  nrank = row
}
act neg {  ; ng = 1 when v is below 0
  shares v ng
  ng = 0
  when v >= 0x8000000000000000 { ng = 1 }
}
act isqrt {  ; ir = floor(sqrt(iv))
  shares iv ir
  local x y
  x = iv
  y = (x + 1) / 2
  walk { close when y >= x  x = y  y = (x + iv / x) / 2 }
  ir = x
}
act sdiv {  ; dq = dn / dd, toward 0, dd above 0
  shares dn dd dq v ng
  local m n1
  v = dn  do neg  n1 = ng
  m = dn
  when n1 == 1 { m = 0 - dn }
  dq = m / dd
  when n1 == 1 { dq = 0 - dq }
}
act sayd {  ; say v6 / 10^6, its side read
  shares v6 v ng
  local m ip fr d
  v = v6  do neg
  m = v6
  when ng == 1 { m = 0 - v6  say "-" }
  ip = m / 1000000  fr = m % 1000000
  say ip, "."
  d = 100000
  walk { close when d == 0  say (fr / d) % 10  d = d / 10 }
}
act dec {  ; v6 = (p + q sqrt3)/d * 10^6
  shares p q d v6 R3 dn dd dq
  dn = p * 1000000 + q * R3  dd = d  do sdiv  v6 = dq
}
act sv {
  shares v ng
  do neg
  when ng == 1 { say "-", 0 - v } else { say v }
}
act sayq {  ; (p + q sqrt3)/d, exactly, then its decimal
  shares p q d v v6
  say "("  v = p  do sv  say " + "  v = q  do sv  say " r3)/", d, " = "
  do dec  do sayd
}
act sgn3 {  ; sg: 1 when p + q sqrt3 is above 0, 0 when it is 0, 2 when below
  shares p q sg v ng
  local np nq pp qq
  v = p  do neg  np = ng
  v = q  do neg  nq = ng
  pp = p * p  qq = 3 * q * q
  sg = 0
  when np == 0 and nq == 0 { when p != 0 or q != 0 { sg = 1 } }
  else when np == 1 and nq == 1 { sg = 2 }
  else when np == 0 { when pp > qq { sg = 1 } else { sg = 2 } }
  else { when qq > pp { sg = 1 } else { sg = 2 } }
}
act cosk {  ; cos(ck * 30 degrees) = (ca + cb sqrt3)/2, read from the band: zeta^k + zeta^(12-k) = ca + cb (2z - z^3)
  shares ck ca cb z0 z1 z2 z3 off
  local m t0 t1 t2 t3
  m = ck % 12
  z0 = 1  z1 = 0  z2 = 0  z3 = 0
  walk t from 0 to m { do bturn }
  t0 = z0  t1 = z1  t2 = z2  t3 = z3
  z0 = 1  z1 = 0  z2 = 0  z3 = 0
  walk t from 0 to (12 - m) % 12 { do bturn }
  t0 += z0  t1 += z1  t2 += z2  t3 += z3
  ca = t0  cb = 0 - t3
  when t2 != 0 or t1 != 2 * cb { off += 1 }
}
act chsh {  ; over every a, a2, b, b2 of the grid: the largest |S|, S = E(a,b) - E(a,b2) + E(a2,b) + E(a2,b2), held
  ; as (sp + sq sqrt3) over the arrays' own d; how many settings reach it, the first of them, how many pass 2
  shares sp sq sc s1 s2 s3 s4 ov2 tw p q sg
  local a a2 b b2 P Q
  sp = 0  sq = 0  sc = 0  ov2 = 0
  walk a from 0 to 12 { walk a2 from 0 to 12 { walk b from 0 to 12 { walk b2 from 0 to 12 {
    P = EP[a * 12 + b] - EP[a * 12 + b2] + EP[a2 * 12 + b] + EP[a2 * 12 + b2]
    Q = EQ[a * 12 + b] - EQ[a * 12 + b2] + EQ[a2 * 12 + b] + EQ[a2 * 12 + b2]
    p = P  q = Q  do sgn3
    when sg == 2 { P = 0 - P  Q = 0 - Q }
    p = P - tw  q = Q  do sgn3
    when sg == 1 { ov2 += 1 }
    p = P - sp  q = Q - sq  do sgn3
    when sg == 1 { sp = P  sq = Q  sc = 1  s1 = a  s2 = a2  s3 = b  s4 = b2 }
    else when sg == 0 { sc += 1 }
  } } } }
}
act sayS {
  shares sp sq sc s1 s2 s3 s4 ov2 p q d ed
  p = sp  q = sq  d = ed
  say "  max |S| = "  do sayq
  say "   reached by ", sc, " settings, first a=", s1 * 30, " a'=", s2 * 30, " b=", s3 * 30, " b'=", s4 * 30
  say "; settings with |S| > 2: ", ov2, " of 20736\n"
}

iv = 3000000000000  do isqrt  R3 = ir
iv = 3 * (1 << 58)  do isqrt  R29 = ir
iv = 8000000000000  do isqrt  RT8 = ir

say "== 0. the band read as cos: zeta^k + zeta^(12-k) over (1, z, z^2, z^3), and sqrt3 = 2z - z^3\n"
off = 0
walk k from 0 to 12 {
  ck = k  do cosk  CA[k] = ca  CB[k] = cb
  p = ca  q = cb  d = 2
  say "  cos(", k * 30, ") = "  do sayq  say "\n"
}
say "  readings off the real line (z^2 not 0, or z not 2 * the sqrt3 part): ", off, "\n"
z0 = 1  z1 = 0  z2 = 0  z3 = 0
walk t from 0 to 6 { do bturn }
say "  zeta^6, the half lap between the two observers: ("  v = z0  do sv  say " ", z1, " ", z2, " ", z3, ")\n"

say "\n== 0b. the reading, forced. A reading f of the band is any whole-number-fraction combination of the basis:\n"
say "   f(zeta^k) = f0 c0 + f1 c1 + f2 c2 + f3 c3, with zeta^k = c0 + c1 z + c2 z^2 + c3 z^3 (zeta^4 = zeta^2 - 1, from band.b)\n"
say "   premises: both observers contribute equally, f(zeta^k) = f(zeta^-k); the half lap, f(1) = 1 and f(zeta^6) = -1\n"
walk k from 0 to 12 {
  z0 = 1  z1 = 0  z2 = 0  z3 = 0
  walk tt from 0 to k { do bturn }
  CO[k * 4] = z0  CO[k * 4 + 1] = z1  CO[k * 4 + 2] = z2  CO[k * 4 + 3] = z3
}
nr = 0
walk k from 1 to 6 {
  walk i from 0 to 4 { MN[nr * 5 + i] = CO[k * 4 + i] - CO[(12 - k) * 4 + i]  MD[nr * 5 + i] = 1 }
  MN[nr * 5 + 4] = 0  MD[nr * 5 + 4] = 1
  nr += 1
}
walk i from 0 to 4 { MN[nr * 5 + i] = CO[i]  MD[nr * 5 + i] = 1 }
MN[nr * 5 + 4] = 1  MD[nr * 5 + 4] = 1
nr += 1
walk i from 0 to 4 { MN[nr * 5 + i] = CO[24 + i]  MD[nr * 5 + i] = 1 }
MN[nr * 5 + 4] = 0 - 1  MD[nr * 5 + 4] = 1
nr += 1
nc = 5  nk = 4
say "  the ", nr, " equations on (f0 f1 f2 f3 | right side): five of f(zeta^k) - f(zeta^-k) = 0 (k = 1 .. 5), then f(1) = 1, f(zeta^6) = -1\n"
do showrows
do rref
say "  reduced, by whole numbers and their fractions; rank ", nrank, " of 4 unknowns:\n"
do showrows
nf = 0
walk c from 0 to 4 {
  when PV[c] == 0 { nf += 1  fj = c }
}
say "  free unknowns: ", nf, " (f", fj, ")\n"
walk c from 0 to 4 {
  when PV[c] == 0 { FCn[c] = 0  FCd[c] = 1  FTn[c] = 1  FTd[c] = 1 }
  else {
    r = PR[c]
    FCn[c] = MN[r * nc + 4]  FCd[c] = MD[r * nc + 4]
    xn = MN[r * nc + fj]  xd = MD[r * nc + fj]
    FTn[c] = 0 - xn  FTd[c] = xd
  }
}
say "  so f(zeta^k) = c + e t, with t = f", fj, " = f(zeta) left free:\n"
nleft = 0
walk k from 0 to 12 {
  wn = 0  wd = 1  gn = 0  gd = 1
  walk i from 0 to 4 {
    xn = CO[k * 4 + i]  xd = 1  yn = FCn[i]  yd = FCd[i]  do rmul
    xn = wn  xd = wd  yn = gn  yd = gd  do radd
    gn = wn  gd = wd
  }
  FKn[k] = gn  FKd[k] = gd
  wn = 0  wd = 1  gn = 0  gd = 1
  walk i from 0 to 4 {
    xn = CO[k * 4 + i]  xd = 1  yn = FTn[i]  yd = FTd[i]  do rmul
    xn = wn  xd = wd  yn = gn  yd = gd  do radd
    gn = wn  gd = wd
  }
  FLn[k] = gn  FLd[k] = gd
  say "  ", k * 30, " degrees: f = "  wn = FKn[k]  wd = FKd[k]  do sayw  say " + "  wn = FLn[k]  wd = FLd[k]  do sayw  say " t"
  when FLn[k] == 0 { say "   fixed\n" } else { say "   left to t\n"  nleft += 1 }
}
say "  turns left to t: ", nleft, " of 12, 30 and 150 and 210 and 330 degrees, each as t or -t\n"
say "  the lap: the double turn of 30 degrees is the turn of 60 degrees, f(zeta^2) = 2 f(zeta)^2 - 1; f(zeta^2) = "
wn = FKn[2]  wd = FKd[2]  do sayw  say ", so 2 t^2 - 1 = "  do sayw  say "\n"
say "  in Q(sqrt3), t = (p + q r3)/2, p and q from -4 to 4: those with 2 t^2 - 1 = f(zeta^2), and whether t lies between f(1) = 1 and f(zeta^2):\n"
nsol = 0
walk pp from 0 to 9 { walk qq from 0 to 9 {
  p = pp - 4  q = qq - 4
  w1 = p * p + 3 * q * q  w2 = 2 * p * q
  ; 2 t^2 - 1 = ((w1 - 2) + w2 r3)/2, against f(zeta^2) = FKn/FKd
  when (w1 - 2) * FKd[2] == 2 * FKn[2] and w2 == 0 {
    nsol += 1
    d = 2  say "    t = "  do sayq
    p = 2 - p  q = 0 - q  do sgn3  hi = sg
    p = pp - 4  q = qq - 4  p = p - 1  do sgn3  lo = sg
    when hi == 1 and lo == 1 { say "   between 1 and f(zeta^2): yes\n"  tp = pp - 4  tq = qq - 4 } else { say "   between 1 and f(zeta^2): no\n" }
  }
} }
say "  solutions of 2 t^2 - 1 = 1/2 in the grid: ", nsol, "; the one between: t = ("  v = tp  do sv  say " + "  v = tq  do sv  say " r3)/2\n"
okk = 0
walk k from 0 to 12 {
  ; f(zeta^k) = c + e t, t = (tp + tq r3)/2, against cos(k 30 degrees) = (CA + CB r3)/2
  hp = 2 * FKn[k] * FLd[k] + FLn[k] * FKd[k] * tp
  hq = FLn[k] * FKd[k] * tq
  hd = 2 * FKd[k] * FLd[k]
  when hp * 2 == CA[k] * hd and hq * 2 == CB[k] * hd { okk += 1 }
}
say "  f(zeta^k) = Re zeta^k = (zeta^k + zeta^-k)/2 at ", okk, " of 12 turns\n"

say "\n  a reading of a turn J, real in J: E = A Re J + B Im J + C. The premises at three turns (cos and sin read from the band):\n"
say "    E(0) = 1, E(180) = -1, E(60) = E(-60), each as (coefficient of A, of B, of C | right side)\n"
cc0 = CA[0]  sn0 = CA[9]
cc6 = CA[6]  sn6 = CA[3]
extra = CB[0] + CB[9] + CB[6] + CB[3]
dc = CA[2] - CA[10]  dcq = CB[2] - CB[10]
ds = CA[11] - CA[7]  dsq = CB[11] - CB[7]
say "    cos 0 = ", cc0, "/2, sin 0 = ", sn0, "/2, cos 180 = "  v = cc6  do sv  say "/2, sin 180 = ", sn6, "/2; their sqrt3 parts: ", extra, "\n"
say "    at 60 and -60: the difference of cos is ", dc, " + ", dcq, " r3, of sin is "  v = ds  do sv  say " + ", dsq, " r3 (over 2): B alone, times sqrt3\n"
p = ds  q = dsq  do sgn3
when sg == 1 { say "    the sin difference is above 0, so the third row is B = 0\n" } else { say "    the sin difference is not above 0\n" }
nr = 3  nc = 4  nk = 3
MN[0] = cc0  MD[0] = 2  MN[1] = sn0  MD[1] = 2  MN[2] = 1  MD[2] = 1  MN[3] = 1  MD[3] = 1
MN[4] = cc6  MD[4] = 2  MN[5] = sn6  MD[5] = 2  MN[6] = 1  MD[6] = 1  MN[7] = 0 - 1  MD[7] = 1
MN[8] = 0  MD[8] = 1  MN[9] = 1  MD[9] = 1  MN[10] = 0  MD[10] = 1  MN[11] = 0  MD[11] = 1
walk i from 0 to 12 { wn = MN[i]  wd = MD[i]  do red  MN[i] = wn  MD[i] = wd }
walk i from 0 to 8 { PV[i] = 0 }
do showrows
do rref
say "    reduced: A = "  wn = MN[3]  wd = MD[3]  do sayw  say ", B = "  wn = MN[7]  wd = MD[7]  do sayw
say ", C = "  wn = MN[11]  wd = MD[11]  do sayw  say "   so E = Re J = (J + conj J)/2\n"

say "\n  the joint outcomes: p1 = P(++), p2 = P(+-), p3 = P(-+), p4 = P(--); marginals 1/2 (each side alone is a half) and <xy> = E:\n"
say "    (columns p1 p2 p3 p4 | constant part, part per unit of E)\n"
nr = 4  nc = 6  nk = 4
walk i from 0 to 24 { MN[i] = 0  MD[i] = 1 }
MN[0] = 1  MN[1] = 1  MN[2] = 1  MN[3] = 1  MN[4] = 1
MN[6] = 1  MN[7] = 1  MN[10] = 1  MD[10] = 2
MN[12] = 1  MN[14] = 1  MN[16] = 1  MD[16] = 2
MN[18] = 1  MN[19] = 0 - 1  MN[20] = 0 - 1  MN[21] = 1  MN[23] = 1
walk i from 0 to 8 { PV[i] = 0 }
do showrows
do rref
walk c from 0 to 4 {
  r = PR[c]
  say "    p", c + 1, " = "  wn = MN[r * nc + 4]  wd = MD[r * nc + 4]  do sayw  say " + ("  wn = MN[r * nc + 5]  wd = MD[r * nc + 5]  do sayw  say ") E\n"
}
say "    so P(x, y) = (1 + x y E)/4, the only solution\n"

say "\n== 1. one construction, both readings: the joint turn J = zeta^6 zeta^a zeta^-b = zeta^(6 + a - b); E(a,b) = Re J (forced in 0b)\n"
say "   P(x,y) = (1 + x y E)/4 for x, y = +1 or -1 (forced in 0b)\n"
same = 0
walk a from 0 to 12 { walk b from 0 to 12 {
  m = (6 + a + 12 - b) % 12
  EP[a * 12 + b] = CA[m]  EQ[a * 12 + b] = CB[m]
  ; against -cos(a - b), taken separately
  m2 = (a + 12 - b) % 12
  when CA[m] == 0 - CA[m2] and CB[m] == 0 - CB[m2] { same += 1 }
} }
say "  E(a,b) = -cos(a - b) exactly, over the band's basis: ", same, " of 144 pairs\n"
walk b from 0 to 12 {
  e1 = EP[b]  e2 = EQ[b]
  say "  a=0 b=", b * 30, "  E "  p = e1  q = e2  d = 2  do sayq
  say "   P(++) = P(--) "  p = 2 + e1  q = e2  d = 8  do sayq
  say "   P(+-) = P(-+) "  p = 2 - e1  q = 0 - e2  d = 8  do sayq  say "\n"
}

say "\n== 2. CHSH over the grid (12 settings a side, every a, a', b, b')\n"
tw = 4  ed = 2  do chsh  do sayS
p = 0  q = 0  d = 1  v6 = RT8
say "  2 sqrt2 = "  do sayd  say "  (sqrt 8 by whole numbers; not in Q(sqrt3), not on this band)\n"
a = 0  a2 = 2  b = 1  b2 = 3
P = EP[a * 12 + b] - EP[a * 12 + b2] + EP[a2 * 12 + b] + EP[a2 * 12 + b2]
Q = EQ[a * 12 + b] - EQ[a * 12 + b2] + EQ[a2 * 12 + b] + EQ[a2 * 12 + b2]
say "  at a=0 a'=60 b=30 b'=90: S = "  p = P  q = Q  d = 2  do sayq  say "\n"

say "\n== 3. each reading alone: P_A(+ | a, b) = P(++) + P(+-), P_B(+ | a, b) = P(++) + P(-+)\n"
ha = 0
walk a from 0 to 12 { walk b from 0 to 12 {
  e1 = EP[a * 12 + b]  e2 = EQ[a * 12 + b]
  ; (2 + e)/8 + (2 - e)/8 over 8, exactly
  pa = (2 + e1) + (2 - e1)  qa = e2 - e2
  when pa == 4 and qa == 0 { ha += 1 }
} }
say "  exactly 1/2 for A and for B, whatever the other's setting: ", ha, " of 144 pairs\n"
say "  drawn: 100000 joint readings per pair, each from the high 32 bits of x -> x * 6364136223846793005 + 1442695040888963407, seed 1 (my choice of the randomness)\n"
xs = 1
walk ai from 0 to 2 {
  a = ai * 3
  walk b from 0 to 12 {
    e1 = EP[a * 12 + b]  e2 = EQ[a * 12 + b]
    T1 = (2 + e1) * (1 << 29) + e2 * R29
    T2 = 1 << 31
    T3 = T2 + (2 - e1) * (1 << 29) - e2 * R29
    na = 0  nb = 0  ns = 0
    walk i from 0 to 100000 {
      xs = xs * 6364136223846793005 + 1442695040888963407  u = xs >> 32
      when u < T1 { na += 1  nb += 1  ns += 1 }
      else when u < T2 { na += 1 }
      else when u < T3 { nb += 1 }
      else { ns += 1 }
    }
    say "  a=", a * 30, " b=", b * 30, "  A+ ", na, "  B+ ", nb, "  A alone "  v6 = na * 10  do sayd
    say "  B alone "  v6 = nb * 10  do sayd
    say "  joined: E "  v6 = (2 * ns - 100000) * 10  do sayd
    say "  (exact "  p = e1  q = e2  d = 2  do dec  do sayd  say ")\n"
  }
}

say "\n== 4a. parts carrying their own values: lambda on the turn, A = sign cos(lambda - a), B = -sign cos(lambda - b)\n"
say "   exactly, lambda at the 1200 odd points of 2400 to a turn (none on a sign change)\n"
walk a from 0 to 12 { walk b from 0 to 12 {
  ns = 0
  walk j from 1 to 2400 by 2 {
    d1 = (j + 2400 - 200 * a) % 2400  d2 = (j + 2400 - 200 * b) % 2400
    xa = 0  xb = 0
    when d1 < 600 or d1 > 1800 { xa = 1 }
    when d2 < 600 or d2 > 1800 { xb = 1 }
    when xa != xb { ns += 1 }
  }
  EP[a * 12 + b] = 2 * ns - 1200  EQ[a * 12 + b] = 0
} }
walk b from 0 to 7 {
  say "  a=0 b=", b * 30, "  E = "  v = EP[b]  do sv  say "/1200   -cos = "  p = 0 - CA[b]  q = 0 - CB[b]  d = 2  do sayq  say "\n"
}
tw = 2400  ed = 1200  do chsh  do sayS

say "\n== 4b. the same parts, lambda drawn: 200000 values a seed, 2,400,000 to a turn, from x -> x * 6364136223846793005 + 1442695040888963407\n"
walk seed from 1 to 6 {
  x = seed * 0x9E3779B97F4A7C15
  walk i from 0 to 144 { CN[i] = 0 }
  walk i from 0 to 200000 {
    x = x * 6364136223846793005 + 1442695040888963407
    lam = (x >> 33) % 2400000
    walk k from 0 to 12 {
      d1 = (lam + 2400000 - 200000 * k) % 2400000
      SA[k] = 0
      when d1 < 600000 or d1 > 1800000 { SA[k] = 1 }
    }
    walk a from 0 to 12 { walk b from 0 to 12 { when SA[a] != SA[b] { CN[a * 12 + b] += 1 } } }
  }
  walk i from 0 to 144 { EP[i] = 2 * CN[i] - 200000  EQ[i] = 0 }
  say "  seed ", seed, ":"
  tw = 400000  ed = 200000  do chsh  do sayS
}

say "\n== 4c. parts answering by chance: P(A=+ | lambda) = (1 + cos(lambda - a))/2, P(B=+ | lambda) = (1 - cos(lambda - b))/2,\n"
say "   each side alone; lambda over the band's 12 turns, exactly\n"
hal = 0
walk a from 0 to 12 { walk b from 0 to 12 {
  P = 0  Q = 0
  walk l from 0 to 12 {
    m1 = (l + 12 - a) % 12  m2 = (l + 12 - b) % 12
    P += CA[m1] * CA[m2] + 3 * CB[m1] * CB[m2]
    Q += CA[m1] * CB[m2] + CB[m1] * CA[m2]
  }
  ; E = -(P + Q sqrt3)/48; against -1/2 cos(a - b) = -(ca + cb sqrt3)/4
  m = (a + 12 - b) % 12
  when P == 12 * CA[m] and Q == 12 * CB[m] { hal += 1 }
  EP[a * 12 + b] = 0 - P  EQ[a * 12 + b] = 0 - Q
} }
say "  E(a,b) = -1/2 cos(a - b) exactly: ", hal, " of 144 pairs\n"
tw = 96  ed = 48  do chsh  do sayS

say "\n== 4d. every way the four answers can be carried: A(a), A(a'), B(b), B(b') each +1 or -1\n"
mx = 0  mn = 0
walk c from 0 to 16 {
  x1 = 1  x2 = 1  y1 = 1  y2 = 1
  when c & 1 { x1 = 0 - 1 }
  when c & 2 { x2 = 0 - 1 }
  when c & 4 { y1 = 0 - 1 }
  when c & 8 { y2 = 0 - 1 }
  s = x1 * y1 - x1 * y2 + x2 * y1 + x2 * y2
  v = s  do neg
  when ng == 0 and s > mx { mx = s }
  when ng == 1 and 0 - s > mn { mn = 0 - s }
}
say "  the largest S ", mx, ", the lowest -", mn, ", over 16\n"

say "\n== 5a. the half lap moved: J = zeta^(6 + e + a - b)\n"
walk e from 1 to 3 {
  walk a from 0 to 12 { walk b from 0 to 12 {
    m = (6 + e + a + 12 - b) % 12
    EP[a * 12 + b] = CA[m]  EQ[a * 12 + b] = CB[m]
  } }
  say "  e = ", e * 30, " degrees: E(0,0) = "  p = EP[0]  q = EQ[0]  d = 2  do sayq
  say ", marginals (2 + E)/8 + (2 - E)/8 = 1/2 still\n"
  tw = 4  ed = 2  do chsh  do sayS
}

say "\n== 5b. the two contributions unequal, w and 1 - w: E = -(cos a cos b + s sin a sin b), s = 2 sqrt(w(1 - w)),\n"
say "   P_A(+ | a) = (1 + c cos a)/2, c = 2w - 1 (my choice of how unequal contributions enter)\n"
walk wi from 0 to 3 {
  walk a from 0 to 12 { walk b from 0 to 12 {
    P1 = CA[a] * CA[b] + 3 * CB[a] * CB[b]  Q1 = CA[a] * CB[b] + CB[a] * CA[b]
    sa = (a + 9) % 12  sb = (b + 9) % 12
    P2 = CA[sa] * CA[sb] + 3 * CB[sa] * CB[sb]  Q2 = CA[sa] * CB[sb] + CB[sa] * CA[sb]
    ; over 8
    P = 2 * P1  Q = 2 * Q1
    when wi == 0 { P += 2 * P2  Q += 2 * Q2 }
    when wi == 1 { P += 3 * Q2  Q += P2 }
    EP[a * 12 + b] = 0 - P  EQ[a * 12 + b] = 0 - Q
  } }
  when wi == 0 { say "  w = 1/2 (balance), s = 1, c = 0\n" }
  when wi == 1 { say "  w = 3/4, s = sqrt3/2, c = 1/2\n" }
  when wi == 2 { say "  w = 1, s = 0, c = 1\n" }
  say "    E(0,0) "  p = EP[0]  q = EQ[0]  d = 8  do sayq
  say "   E(90,90) "  p = EP[3 * 12 + 3]  q = EQ[3 * 12 + 3]  d = 8  do sayq
  say "   E(30,60) "  p = EP[1 * 12 + 2]  q = EQ[1 * 12 + 2]  d = 8  do sayq
  say "   E(60,90) "  p = EP[2 * 12 + 3]  q = EQ[2 * 12 + 3]  d = 8  do sayq  say "\n"
  say "    P_A(+ | a=0, any b) "
  when wi == 0 { p = 4  q = 0 } else when wi == 1 { p = 4 + CA[0]  q = CB[0] } else { p = 4 + 2 * CA[0]  q = 2 * CB[0] }
  d = 8  do sayq
  say "   P_A(+ | a=30, any b) "
  when wi == 0 { p = 4  q = 0 } else when wi == 1 { p = 4 + CA[1]  q = CB[1] } else { p = 4 + 2 * CA[1]  q = 2 * CB[1] }
  d = 8  do sayq  say "\n"
  tw = 16  ed = 8  do chsh  say "  "  do sayS
}

say "\n== 5c. one observer only: A's reading at every a is + with 1/2, - with 1/2; nothing in it is E.\n"
say "   B taken to be -A (the one side's reading carried to the other): E(a,b) = -1 for every pair\n"
walk i from 0 to 144 { EP[i] = 0 - 2  EQ[i] = 0 }
tw = 4  ed = 2  do chsh  do sayS
end 0
