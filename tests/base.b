; base: values held on the structure, checked by its own laws: what is added and then taken away comes back; adding in
; either order is the same; times a small value is walking the other that many times; times in either order is the
; same; decimal written in and out again is the same. And the band itself: 12 positions, each its own, home after 12.
use "../base.b"
whole XA u8         ; values kept: x, y, and a result
whole XB u8
whole XC u8
whole XD u8         ; decimal digits of a number, lowest first
do base_start
make XA 64
make XB 64
make XC 64
make XD 32
; the band: 12 pairs, each different, the walk home after 12
ok = 0
walk i from 0 to 12 { walk j from 0 to 12 { when i != j and PC[i] != PC[j] { ok += 1 } } }
say "the band: ", ok, " of 132 pairs of positions differ; "
c = PC[0]
k = 0
walk { s0 = ST[c]  c = s0 & 15  k += 1  close when s0 >= 16 }
say "home after ", k, " steps\n"

act num {  ; VA := the value of the decimal number nv (its digits put in VTX)
  shares na nb nr ntx nv vd
  v = nv
  n = 0
  walk { XD[n] = 48 + v % 10  n += 1  v = v / 10  close when v == 0 }
  walk j from 0 to n { VTX[j] = XD[n - 1 - j] }
  ntx = n
  do v_read
}
act keep {  ; XA, XB, XC := VA, VB, VR, with their lengths
  shares ka kb kc na nb nr
  walk j from 0 to na { XA[j] = VA[j] }
  walk j from 0 to nb { XB[j] = VB[j] }
  walk j from 0 to nr { XC[j] = VR[j] }
  ka = na  kb = nb  kc = nr
}
act a_from {  ; VA := XA (fr 0), XB (1) or XC (2)
  shares fr ka kb kc na
  when fr == 0 { walk j from 0 to ka { VA[j] = XA[j] }  na = ka }
  else when fr == 1 { walk j from 0 to kb { VA[j] = XB[j] }  na = kb }
  else { walk j from 0 to kc { VA[j] = XC[j] }  na = kc }
}
act b_from {
  shares fr ka kb kc nb
  when fr == 0 { walk j from 0 to ka { VB[j] = XA[j] }  nb = ka }
  else when fr == 1 { walk j from 0 to kb { VB[j] = XB[j] }  nb = kb }
  else { walk j from 0 to kc { VB[j] = XC[j] }  nb = kc }
}
act r_is_c {  ; ss: VR is XC
  shares kc nr ss
  ss = 0
  when nr == kc {
    ss = 1
    walk j from 0 to nr { when VR[j] != XC[j] { ss = 0  close } }
  }
}
act rnd {
  shares seed
  seed = seed ^ (seed << 13)
  seed = seed ^ (seed >> 7)
  seed = seed ^ (seed << 17)
}
seed = 88172645463325252
back = 0
order = 0
walked = 0
torder = 0
written = 0
nt = 3000
walk t from 0 to nt {
  do rnd  x = seed % 1000000007
  do rnd  y = seed % 100003
  when t % 3 == 0 { do rnd  x = seed  do rnd  y = seed % 100000000000 }
  ; x and y, kept
  nv = y  do num  do v_ab
  nv = x  do num
  do keep
  ; (x + y) - y = x
  do v_add
  do v_ra
  fr = 1  do b_from
  do v_take
  fr = 0  do a_from
  walk j from 0 to na { XC[j] = VA[j] }  kc = na
  do r_is_c
  back += ss
  ; x + y = y + x
  fr = 0  do a_from  fr = 1  do b_from  do v_add
  walk j from 0 to nr { XC[j] = VR[j] }  kc = nr
  fr = 1  do a_from  fr = 0  do b_from  do v_add
  do r_is_c
  order += ss
  ; y times k (k < 12) = y walked k times from home
  kk = t % 12
  na = 0
  fr = 1  do b_from
  walk r from 0 to kk { do v_add  do v_ra }
  walk j from 0 to na { XC[j] = VA[j] }  kc = na
  fr = 1  do a_from
  vd = kk  do v_small
  do v_times
  do r_is_c
  walked += ss
  ; x times y = y times x
  fr = 0  do a_from  fr = 1  do b_from  do v_times
  walk j from 0 to nr { XC[j] = VR[j] }  kc = nr
  fr = 1  do a_from  fr = 0  do b_from  do v_times
  do r_is_c
  torder += ss
  ; decimal in and out
  fr = 0  do a_from
  do v_write
  v = 0
  walk j from 0 to ntx { v = v * 10 + VTX[j] - 48 }
  when v == x { written += 1 }
}
say "added then taken away, back: ", back, " of ", nt, "\n"
say "adding in either order, the same: ", order, " of ", nt, "\n"
say "times k, the same as walking k times: ", walked, " of ", nt, "\n"
say "times in either order, the same: ", torder, " of ", nt, "\n"
say "decimal in and out, the same: ", written, " of ", nt, "\n"
