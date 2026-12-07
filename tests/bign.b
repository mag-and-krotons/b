; bign: values of many bands checked by their own laws. A prime's half turn (Euler): a^((p-1)/2) under p is home or
; half a turn (1 or p - 1), and a^(p-1) is home. Division: q * b + r is a, r below b. Rabin's root and square: under
; two primes p, q, each 3 past a multiple of 4, a value at home under both half turns has a root only the holder of p
; and q can make (the power (p+1)/4 in each, joined), and anyone checks it by squaring under n = p q.
use "../bign.b"
whole T u8
act dec {  ; slot sx := the decimal text in T
  shares na nb nr ntx sx vd vroom
  walk j from 0 to #T { VTX[j] = T[j] }
  ntx = #T
  do set_dec
}
vroom = 200
nslot = 60
do big_start
; slots: 0 p, 1 q, 2 n, 3 one, 4 two, 5 three, 6 four, 7 .. 12 working, 20 .. 34 powmod's own
text T "170141183460469231731687303715884105727"  sx = 0  do dec
text T "2305843009213693951"  sx = 1  do dec
sx = 3  vd = 1  do set_small
sx = 4  vd = 2  do set_small
sx = 5  vd = 3  do set_small
sx = 6  vd = 4  do set_small
tb = 20
; Euler at p = 2^127 - 1: 3^((p-1)/2) and 3^(p-1)
m1 = 0  m2 = 3  mr = 7  do subv                       ; p - 1
m1 = 7  m2 = 4  mr = 8  md = 9  do divs               ; (p - 1)/2
pb = 5  pe = 8  pm = 0  pr = 10  do powmod
say "3^((p-1)/2) under p = 2^127 - 1: "  sx = 10  do say_slot
s1 = 10  s2 = 7  do same_slot
when ss == 1 { say "  (p - 1: half a turn; 3 is not a square there)\n" } else { s2 = 3  do same_slot  when ss == 1 { say "  (1: home)\n" } else { say "  NEITHER\n" } }
pb = 5  pe = 7  pm = 0  pr = 10  do powmod
say "3^(p-1) under p: "  sx = 10  do say_slot  say "\n"
; division law on n = p q and a value
m1 = 0  m2 = 1  mm = 0  do mulmod
sx = 0  do lda  sx = 1  do ldb  do v_times  sx = 2  do str
say "n = p q = "  sx = 2  do say_slot  say "\n"
text T "98765432109876543210987654321"  sx = 11  do dec
m1 = 2  m2 = 11  mr = 12  md = 13  do divs
sx = 12  do lda  sx = 11  do ldb  do v_times  do v_ra  sx = 13  do ldb  do v_add  sx = 14  do str
s1 = 14  s2 = 2  do same_slot
say "n = (n / a) a + (n mod a): ", ss, "\n"
; Rabin: m := a text's value, moved a step at a time until home under both half turns
text T "1234567890123456789012345678901234567890"  sx = 15  do dec
m1 = 1  m2 = 3  mr = 16  do subv  m1 = 16  m2 = 4  mr = 17  md = 9  do divs     ; (q - 1)/2 in 17
m1 = 0  m2 = 3  mr = 16  do subv  m1 = 16  m2 = 4  mr = 18  md = 9  do divs     ; (p - 1)/2 in 18
mv = 0
walk {
  m1 = 15  m2 = 0  mr = 16  md = 19  do divs  pb = 19  pe = 18  pm = 0  pr = 16  do powmod
  s1 = 16  s2 = 3  do same_slot  hp = ss
  m1 = 15  m2 = 1  mr = 16  md = 19  do divs  pb = 19  pe = 17  pm = 1  pr = 16  do powmod
  s1 = 16  s2 = 3  do same_slot  hq = ss
  close when hp == 1 and hq == 1
  m1 = 15  m2 = 3  mr = 15  do addv
  mv += 1
}
say "the value, moved ", mv, " steps to stand at home under both half turns\n"
; the root under each: m^((p+1)/4), m^((q+1)/4)
m1 = 0  m2 = 3  mr = 16  do addv  m1 = 16  m2 = 6  mr = 17  md = 9  do divs     ; (p + 1)/4
m1 = 15  m2 = 0  mr = 16  md = 19  do divs  pb = 19  pe = 17  pm = 0  pr = 40  do powmod   ; sp
m1 = 1  m2 = 3  mr = 16  do addv  m1 = 16  m2 = 6  mr = 17  md = 9  do divs     ; (q + 1)/4
m1 = 15  m2 = 1  mr = 16  md = 19  do divs  pb = 19  pe = 17  pm = 1  pr = 41  do powmod   ; sq
; joined: s = sq + q * ((sp - sq) * q^(p-2) mod p); with (sp - sq) taken as sp + p - (sq mod p)
m1 = 0  m2 = 4  mr = 16  do subv                                                    ; p - 2
m1 = 1  m2 = 0  mr = 9  md = 19  do divs  pb = 19  pe = 16  pm = 0  pr = 42  do powmod   ; q^(p-2) under p
m1 = 41  m2 = 0  mr = 9  md = 43  do divs                                           ; sq mod p
m1 = 40  m2 = 0  mr = 44  do addv  m1 = 44  m2 = 43  mr = 44  do subv              ; sp + p - sq mod p
m1 = 44  m2 = 42  mm = 0  mr = 45  do mulmod                                        ; t
sx = 1  do lda  sx = 45  do ldb  do v_times  do v_ra  sx = 41  do ldb  do v_add  sx = 46  do str   ; s
say "the root, made by the holder of p and q: "  sx = 46  do say_slot  say "\n"
m1 = 46  m2 = 46  mm = 2  mr = 47  do mulmod
m1 = 15  m2 = 2  mr = 9  md = 48  do divs
s1 = 47  s2 = 48  do same_slot
say "its square under n is the value: ", ss, "\n"
