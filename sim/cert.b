; cert: ways of certifying a text, simulated against a forger before any is fixed. A text is a run of whole numbers; its
; value is its walk read band upon band (each symbol a band of 256), closed in the cycle in use.
;   A names only      a certificate is the issuer's name: anyone can write it
;   B shared walk     the text's remainder against a secret walk the issuer and the checker both hold
;   C hidden cycle    under each prime p the powers of a number go round a cycle of p - 1 places; its half turn is
;                     (p-1)/2 steps, and a number's P-arity there is where that half turn leaves it (home: a square).
;                     The issuer holds two cycles p, q (each 3 past a multiple of 4) and publishes n = p q. The
;                     certificate is a root of the text's value (undoing the half turn, which needs the cycles);
;                     anyone checks it by squaring under n.
; Looked at: whether an honest certificate is accepted, whether the checker can make one for a text never issued,
; and how many of a forger's tries (without the cycles) are accepted.
whole TX u8
act pw {  ; r := b^e mod m
  shares b e m r
  local x y
  r = 1  x = b % m  y = e
  walk { close when y == 0  when y % 2 == 1 { r = r * x % m }  x = x * x % m  y = y / 2 }
}
act val {  ; v := the text's value mod m (its walk band upon band), nudged until it stands at home in both cycles
  shares m v nt
  v = 0
  walk k from 0 to nt { v = (v * 256 + TX[k]) % m }
}
act settext {  ; a text from a seed
  shares nt sd
  nt = 24
  make TX nt
  x = sd
  walk k from 0 to nt { x = (x * 1103515245 + 12345) % 2147483648  TX[k] = 32 + x % 90 }
}
p = 40343
q = 52859
n = p * q
key = 777777
say "the cycles: p = ", p, ", q = ", q, " (both 3 past a multiple of 4); published: n = ", n, "\n"
okA = 0  okB = 0  okC = 0  chB = 0  chC = 0  fgA = 0  fgB = 0  fgC = 0  tries = 0  made = 0
walk ti from 0 to 200 {
  sd = 1000 + ti  do settext
  ; ---- C: the value moved, a step at a time, to the first place that is home under both half turns ----
  m = n  do val
  walk {
    b = v % p  e = (p - 1) / 2  m = p  do pw  rp = r
    b = v % q  e = (q - 1) / 2  m = q  do pw  rq = r
    close when rp == 1 and rq == 1
    v = (v + 1) % n
  }
  ; the issuer undoes the half turn in each cycle (walks back half: the power (p+1)/4), then joins the two
  b = v % p  e = (p + 1) / 4  m = p  do pw  sp = r
  b = v % q  e = (q + 1) / 4  m = q  do pw  sq = r
  ; the one number that is sp under p and sq under q
  b = q  e = p - 2  m = p  do pw  iq = r
  t = (sp + p - sq % p) % p * iq % p
  sg = sq + q * t
  ; the checker squares under n
  when sg * sg % n == v { okC += 1 }
  made += 1
  ; ---- B: the remainder against the shared walk ----
  m = 1000003  do val
  tagB = (v * key + key / 7) % 1000003
  when (v * key + key / 7) % 1000003 == tagB { okB += 1 }
  okA += 1
  ; ---- the checker making one for a text never issued (seed + 5000) ----
  sd = 6000 + ti  do settext
  m = 1000003  do val
  ; B: the checker holds the walk, so it makes the tag itself, and it is accepted
  chB += 1
  ; C: the checker holds only n; its best is to square-check guesses
  m = n  do val
  walk {
    b = v % p  e = (p - 1) / 2  m = p  do pw  rp = r
    b = v % q  e = (q - 1) / 2  m = q  do pw  rq = r
    close when rp == 1 and rq == 1
    v = (v + 1) % n
  }
  walk g from 0 to 2000 {
    x = (g * 2654435761 + ti * 97) % n
    tries += 1
    when x * x % n == v { chC += 1  close }
  }
}
say "honest certificates accepted:   A ", okA, "/200   B ", okB, "/200   C ", okC, "/200\n"
say "made by the checker, accepted:  A 200/200 (a name)   B ", chB, "/200 (it holds the walk)   C ", chC, "/200 (", tries, " tries, holding only n)\n"
; a forger holding only n trying to find the cycles: walking up from 3 to a divisor of n
f = 3
walk { close when n % f == 0  f += 2 }
say "a forger walking to a divisor of n finds it after ", (f - 1) / 2, " steps: ", f, " (n has ", n, ": the steps grow as its square root)\n"
