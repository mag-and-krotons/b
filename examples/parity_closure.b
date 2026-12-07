; closure: the walk of P-arities from closure and resolution alone, with no primes. Each n's walk over its divisors
; comes home (0) unless n stands at the centre of its own half turn (a square), where it resolves to 1. So each n's
; step is that, less the steps of its divisors below it. Then the walk read through the far end:
; L(x) = isqrt(x) less the walk at every x/b, b >= 2.
whole ST u64        ; each n's step (with its side: 2^63 and above below home)
whole DS u64        ; the steps of n's divisors below n, added
whole LW u64        ; the walk
whole OM u8
whole SPF u32
X = 1000000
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
; the same walk from half turns: each prime half a lap
make OM X + 1
make SPF X + 1
walk p from 2 to X + 1 {
  when SPF[p] == 0 { SPF[p] = p  when p <= 1000 { q = p * p  walk { close when q > X  when SPF[q] == 0 { SPF[q] = p }  q += p } } }
}
walk n from 2 to X + 1 { OM[n] = OM[n / SPF[n]] + 1 }
same = 0
walk n from 1 to X + 1 {
  s = 1
  when OM[n] % 2 == 1 { s = 0 - 1 }
  when s == ST[n] { same += 1 }
}
say "steps from closure alone equal the half turns' P-arities at ", same, " of ", X, "\n"
; the far end: L(x) = isqrt(x) - sum over b >= 2 of L(x/b)
held = 0
walk x from 1 to X + 1 {
  t = 0
  walk b from 2 to x + 1 { t += LW[x / b] }
  rr = 0
  walk { close when (rr + 1) * (rr + 1) > x  rr += 1 }
  when LW[x] == rr - t { held += 1 }
  close when x == 20000
}
say "L(x) = isqrt(x) less the walk at x/b, b >= 2: held at ", held, " of 20000\n"
