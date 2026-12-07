; one power under a modulus of about 1536 and 3072 bits (the modulus made from 7^k + 2, the exponent the same size)
use "../bign.b"
vroom = 900
nslot = 40
do big_start
sx = 0  vd = 7  do set_small
sx = 1  vd = 1  do set_small
walk r from 0 to 1 {
  ; slot 2 := 7^k, k = 547 (about 1536 bits) or 1094 (about 3072 bits), walked by times
  sx = 2  vd = 1  do set_small
  kk = 547
  when r == 1 { kk = 1094 }
  walk k from 0 to kk { sx = 2  do lda  sx = 0  do ldb  do v_times  sx = 2  do str }
  sx = 3  vd = 4  do set_small
  m1 = 2  m2 = 3  mr = 2  do addv
  say "modulus of ", PL[2], " bands: "
  pb = 0  pe = 2  pm = 2  pr = 4  tb = 10  do powmod
  say "7^m under m: "
  ; its cells of 8 bands, the top three and the lowest
  sx = 4  do lda
  nc = (na + 7) / 8
  walk ci from 0 to 3 {
    c = nc - 1 - ci
    v = 0
    walk bb from 0 to 8 { j = 8 * c + 7 - bb  d = 0  when j < na { d = PS[VA[j]] }  v = v * 12 + d }
    say v, " "
  }
  v = 0
  walk bb from 0 to 8 { j = 7 - bb  d = 0  when j < na { d = PS[VA[j]] }  v = v * 12 + d }
  say "... lowest ", v, "\n"
}
