; ramanujan.b: 1 + 2 + 3 + ... read against what is held; the remainder, as whole numbers and their fractions.
; A value is a whole number (two's complement when below 0); a fraction is a pair (num, den), den above 0.
use "../band.b"

whole BN u64
whole NS u64
whole NK u64
whole KK u64
whole BD u64
make BN 16
make BD 16

act sv {  ; say a value, its side read
  shares v
  when v >= 0x8000000000000000 { say "-", 0 - v } else { say v }
}
act gcd {
  shares gx gy gg
  local a b t
  a = gx  b = gy
  walk { close when b == 0  t = a % b  a = b  b = t }
  gg = a
}
act red {  ; rn/rd in lowest terms, the side on rn
  shares rn rd gx gy gg
  local neg m
  neg = 0
  m = rn
  when rn >= 0x8000000000000000 { neg = 1  m = 0 - rn }
  when m == 0 { rd = 1 } else {
    gx = m  gy = rd  do gcd
    m = m / gg  rd = rd / gg
  }
  when neg == 1 { rn = 0 - m } else { rn = m }
}
act sayr {
  shares rn rd v
  v = rn  do sv
  when rd != 1 { say "/", rd }
}
act radd {  ; r = a + b
  shares an ad bn bd rn rd
  rn = an * bd + bn * ad
  rd = ad * bd
  do red
}
act rmul {  ; r = a * b
  shares an ad bn bd rn rd
  rn = an * bn
  rd = ad * bd
  do red
}
act pw {  ; pr = px ^ pe
  shares px pe pr
  pr = 1
  walk i from 0 to pe { pr = pr * px }
}

say "== 1. the sharp cut: the text is the partial sums, the held part is the area\n"
say "each term n against its own strip of area, (n^2 - (n-1)^2)/2:\n"
walk n from 1 to 6 {
  rn = 2 * n - (n * n - (n - 1) * (n - 1))  rd = 2  do red
  say "  term ", n, " leaves "  do sayr  say "\n"
}
make NS 8
NS[0] = 10  NS[1] = 100  NS[2] = 1000  NS[3] = 1000000
walk j from 0 to 4 {
  N = NS[j]
  S = 0
  walk n from 1 to N + 1 { S += n }
  say "N ", N, "  text S(N) ", S
  rn = 2 * S - N * N  rd = 2  do red
  say "  remainder against N^2/2: "  do sayr
  rn = 2 * S - N * N - N  rd = 2  do red
  say "  against N^2/2 + N/2: "  do sayr  say "\n"
  ; the held part shifted: (N + p/4)^2 / 2
  walk p from 1 to 5 {
    rn = 32 * S - (4 * N + p) * (4 * N + p)  rd = 32  do red
    say "    held (N + ", p, "/4)^2/2 leaves "  do sayr
    ; the same less its part growing with N: N(1/2 - p/4)
    an = rn  ad = rd  bn = 0 - (2 * N - p * N)  bd = 4  do radd
    say "   its constant "  do sayr  say "\n"
  }
}

say "\n== 2. smooth cuts f(x) = (1 - x)^k: the text is the sum of n f(n/N), the held part N^2 * (integral of x f) = N^2/((k+1)(k+2))\n"
make NK 8
NK[0] = 10  NK[1] = 100  NK[2] = 500
make KK 8
KK[0] = 1  KK[1] = 2  KK[2] = 3  KK[3] = 4  KK[4] = 6
walk ki from 0 to 5 {
  k = KK[ki]
  C = (k + 1) * (k + 2)
  walk j from 0 to 3 {
    N = NK[j]
    S = 0
    walk n from 0 to N + 1 { px = N - n  pe = k  do pw  S += n * pr }
    px = N  pe = k + 2  do pw  Nk2 = pr
    px = N  pe = k  do pw  Nk = pr
    rn = S * C - Nk2  rd = Nk * C  do red
    say "k ", k, "  N ", N, "  remainder "  do sayr
    ; what is left over -1/12, seen at the scale N^2
    an = rn  ad = rd  bn = 1  bd = 12  do radd
    an = rn  ad = rd  bn = N * N  bd = 1  do rmul
    say "   (remainder + 1/12) * N^2 = "  do sayr  say "\n"
  }
}

say "\n== 2b. the same cut, its held part shifted: N -> N + 1/2 in the held N^2/((k+1)(k+2))\n"
walk ki from 1 to 4 {
  k = KK[ki]
  C = (k + 1) * (k + 2)
  N = 100
  S = 0
  walk n from 0 to N + 1 { px = N - n  pe = k  do pw  S += n * pr }
  px = N  pe = k  do pw  Nk = pr
  ; S/N^k - (2N+1)^2/(4C)
  rn = 4 * S * C - Nk * (2 * N + 1) * (2 * N + 1)  rd = 4 * Nk * C  do red
  say "k ", k, "  N ", N, "  remainder "  do sayr  say "\n"
}

say "\n== 2c. the text's positions shifted by 1/2: the sum of (n + 1/2) f((n + 1/2)/N), held part unchanged\n"
walk ki from 1 to 4 {
  k = KK[ki]
  C = (k + 1) * (k + 2)
  walk j from 0 to 3 {
    N = NK[j]
    S = 0
    walk n from 0 to N { px = 2 * N - 2 * n - 1  pe = k  do pw  S += (2 * n + 1) * pr }
    px = 2  pe = k + 1  do pw  P2 = pr
    px = N  pe = k  do pw  Nk = pr
    rn = S * C - P2 * Nk * N * N  rd = P2 * Nk * C  do red
    say "k ", k, "  N ", N, "  remainder "  do sayr
    an = rn  ad = rd  bn = 0 - 1  bd = 24  do radd
    an = rn  ad = rd  bn = N * N  bd = 1  do rmul
    say "   (remainder - 1/24) * N^2 = "  do sayr  say "\n"
  }
}

say "\n== 3. the step correction: Bernoulli numbers from sum_{j<=m} C(m+1, j) B_j = 0, B_0 = 1\n"
BN[0] = 1  BD[0] = 1
walk m from 1 to 9 {
  sn = 0  sd = 1
  walk jj from 0 to m {
    ; C(m+1, jj)
    c = 1
    walk i from 0 to jj { c = c * (m + 1 - i) / (i + 1) }
    an = sn  ad = sd  bn = c * BN[jj]  bd = BD[jj]  do radd
    sn = rn  sd = rd
  }
  an = 0 - sn  ad = sd  bn = 1  bd = m + 1  do rmul
  BN[m] = rn  BD[m] = rd
  say "  B_", m, " = "  do sayr  say "\n"
}
an = 0 - BN[2]  ad = BD[2]  bn = 1  bd = 2  do rmul
say "  the constant at the origin, -B_2/2! * g'(0) with g(x) = x, g'(0) = 1: "  do sayr  say "\n"
an = BN[2]  ad = BD[2]  bn = 1  bd = 2  do rmul
say "  the same at a sharp cut N, +B_2/2! * g'(N), g'(N) = 1: "  do sayr  say "\n"
say "  sharp: N^2/2 + g(N)/2 + (1/12)(g'(N) - g'(0)) = N^2/2 + N/2 + 0\n"
; Hurwitz at shift a: -B_2(a)/2, B_2(a) = a^2 - a + 1/6
walk q from 0 to 5 {
  ; a = q/4
  rn = 0 - (12 * q * q - 48 * q + 32)  rd = 384  do red
  say "  shift a = ", q, "/4: -B_2(a)/2 = "  do sayr  say "\n"
}

say "\n== 4. the mirror s <-> 1 - s: zeta(s) = 2^s pi^(s-1) sin(pi s / 2) Gamma(1 - s) zeta(1 - s), at s = -1\n"
; a value with pi carried as its power: (num, den, e) meaning num/den * pi^e
; sin(-pi/2): a twelfth of a turn is pi/6; -pi/2 is 9 twelfths on (12 - 3), turned on the band
z0 = 1  z1 = 0  z2 = 0  z3 = 0
walk t from 0 to 9 { do bturn }
say "  zeta^9 on the band (over 1, z, z^2, z^3): (", z0, " ", z1, " ", z2, " "  v = z3  do sv  say ")"
say "  = -z^3, and z^3 is the quarter turn i, so sin(-pi/2) = "  v = z3  do sv  say "\n"
z0 = 1  z1 = 0  z2 = 0  z3 = 0
walk t from 0 to 6 { do bturn }
say "  zeta^6 (the pi phase shift): ("  v = z0  do sv  say " ", z1, " ", z2, " ", z3, ")\n"
s9 = z3
; zeta(2) = (-1)^(1+1) B_2 (2 pi)^2 / (2 * 2!) : rational part B_2 * 4 / 4, pi^2
an = BN[2]  ad = BD[2]  bn = 4  bd = 4  do rmul
zn = rn  zd = rd  ze = 2
say "  zeta(2) = "  do sayr  say " pi^", ze, "\n"
; 2^-1 * pi^-2 * sin(-pi/2) * Gamma(2) * zeta(2)
z0 = 1  z1 = 0  z2 = 0  z3 = 0
walk t from 0 to 9 { do bturn }
an = 1  ad = 2  bn = z3  bd = 1  do rmul
an = rn  ad = rd  bn = 1  bd = 1  do rmul
an = rn  ad = rd  bn = zn  bd = zd  do rmul
pe2 = ze - 2
say "  zeta(-1) = 2^-1 * pi^-2 * (-1) * Gamma(2) * zeta(2) = "  do sayr  say " pi^", pe2, "\n"
end 0
