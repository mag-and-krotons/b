; band: the structure run, every closing found by walking (band.b)
use "../band.b"

act sv {
  shares v
  when v >= 0x8000000000000000 { say "-", 0 - v } else { say v }
}
act showw {
  shares v w0 w1 w2 w3
  say "("  v = w0  do sv  say " "  v = w1  do sv  say " "  v = w2  do sv  say " "  v = w3  do sv  say ")"
}

; the band: every n in 0 .. 11 has its own position, and the position gives n back
ok = 0
walk n from 0 to 12 { bn = n  do bpos  do bnum  when bn == n { ok += 1 } }
say "band: ", ok, " of 12 positions give their n back\n"
; and it closes at 12: the first n past 0 at (0, 0)
n = 1
walk { bn = n  do bpos  close when bp == 0 and bq == 0  n += 1 }
say "band: home first at ", n, "\n"

; taking away by adding the rest of the lap: n - m + m = n, for every pair
ok = 0
walk a from 0 to 12 { walk b from 0 to 12 { bn = a  bw = b  do btake  when (bn + b) % 12 == a { ok += 1 } } }
say "taking away: ", ok, " of 144 pairs come back\n"

; the twist: home after how many turns; which turn is a quarter, which a third
z0 = 1  z1 = 0  z2 = 0  z3 = 0
k = 0
walk { do bturn  k += 1  close when z0 == 1 and z1 == 0 and z2 == 0 and z3 == 0 }
say "twist: home first after ", k, " turns\n"

; a steady walk: the same value every step. When does it come back?
make W 64
say "a steady walk (every step 1): its remainder after k steps\n"
walk kk from 1 to 25 {
  walk d from 0 to kk { W[d] = 1 }
  bk = kk
  do bwalk
  do bhome
  when bz == 1 { say "  back after ", kk, " steps\n" }
}

; a walk that is not steady: what remains
W[0] = 1  W[1] = 2  W[2] = 3
bk = 3
do bwalk
say "the walk 1 2 3 leaves "
do showw
say "\n"
; the same walk, then the same again turned half a lap (6 steps on): comes back?
walk d from 0 to 12 { W[d] = 0 }
W[0] = 1  W[1] = 2  W[2] = 3  W[6] = 1  W[7] = 2  W[8] = 3
bk = 12
do bwalk
do bhome
say "the walk 1 2 3, and again half a lap on: "
when bz == 1 { say "back\n" } else { do showw  say "\n" }
