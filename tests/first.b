; first: every act of the language once, checked against what it must give
whole s u8
whole w u64
whole c u32
take s from arg 1
make w 10
make c 256
walk p from 0 to #s { c[s[p]] += 1 }
say "symbols ", #s, " args ", args, "\n"
walk x from 0 to 256 {
  when c[x] > 0 { say hex x 2, " ", c[x], "\n" }
}
sum = 0
walk i from 0 to 10 { w[i] = i * i  sum += w[i] }
say "squares ", sum, " ", 100 / 7, " ", 100 % 7, " ", 1 << 40, " ", (5 - 7) >> 60, "\n"
k = 0
walk { k += 3  close when k > 20 }
odd = 0
walk i from 0 to 10 { next when i % 2 == 0  odd += i }
say "k ", k, " odd ", odd, " by3 "
walk i from 1 to 12 by 3 { say i, " " }
say "\n"
when k == 21 and not (odd != 25) { say "and/not ok\n" } else { say "and/not wrong\n" }
when k == 1 or odd == 25 { say "or ok\n" }
w.8[8] = 0x0102030405060708
say hex w.1[8] 2, hex w.2[9] 4, hex w.4[12] 8, " ", hex w[1] 16, "\n"
give s #s to arg 2
give s #s to arg 3
drop arg 3
drop arg 3
do twice
do twice
say "acts ", t, "\n"

act twice {
  shares t
  t += 1
}
; values shown together, from inside walks: every one where it was (a register an earlier item disturbed, once)
walk i from 0 to 3 { u = i * 2  v = u + 1  w2 = v + i  y = w2 * 3  z = y + u  say i, " ", u, " ", v, " ", w2, " ", y, " ", z, "\n" }
end 3
