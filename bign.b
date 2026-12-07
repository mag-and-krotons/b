; bign: values of many bands, kept in slots, and their powers under a modulus. The base (base.b) with room for vroom
; bands; every operation is the base's own, read from the band.
;   big_start            vroom bands each, nslot slots
;   set_dec              slot sx := the decimal number in VTX[0 .. ntx)
;   say_slot             slot sx written in decimal
;   set_small            slot sx := the value vd steps from home (vd < 12)
;   mulmod               slot mr := slot m1 * slot m2 mod slot mm
;   addv subv            slot mr := slot m1 + slot m2, slot m1 - slot m2 (m1 not below m2)
;   divs                 slot mr := slot m1 / slot m2, slot md := slot m1 mod slot m2
;   powmod               slot pr := slot pb ^ slot pe mod slot pm: the exponent's bands from the top, the result
;                        raised to the twelfth (squared, squared, squared, times its fourth) then times b to the band;
;                        b^0 .. b^11 held in slots tb .. tb + 11
;   same_slot            ss: slots s1 and s2 hold the same value
; Under one modulus every product is divided by the same value, so its multiples 1 m .. 11 m are walked once (adding m
; to the last) and held: each band then needs one comparison from the top and one taking away (mod_m).
use "base.b"

whole PV u8
whole PL u64
whole MV u8         ; the modulus's multiples 1 .. 11, vroom + 1 bands each
whole ML u64

act big_start {
  shares na nb nr nslot vd vroom
  do base_start
  do base_room
  make PV vroom * nslot
  make PL nslot
  make MV 12 * (vroom + 2)
  make ML 12
  held_m = 99999
}
act lda {
  shares na sx vroom
  walk j from 0 to PL[sx] { VA[j] = PV[vroom * sx + j] }
  na = PL[sx]
}
act ldb {
  shares nb sx vroom
  walk j from 0 to PL[sx] { VB[j] = PV[vroom * sx + j] }
  nb = PL[sx]
}
act str {  ; slot sx := VR (a slot written is no longer the held modulus)
  shares held_m nr sx vroom
  when sx == held_m { held_m = 99999 }
  when nr > vroom { say "bign: a value past its room\n"  end 1 }
  walk j from 0 to nr { PV[vroom * sx + j] = VR[j] }
  PL[sx] = nr
}
act sta {  ; slot sx := VA
  shares held_m na sx vroom
  when sx == held_m { held_m = 99999 }
  when na > vroom { say "bign: a value past its room\n"  end 1 }
  walk j from 0 to na { PV[vroom * sx + j] = VA[j] }
  PL[sx] = na
}
act set_dec {
  shares na nb nr ntx sx vd vroom
  do v_read
  do sta
}
act say_slot {
  shares na nb nr ntx sx vd vo vroom
  do lda
  do v_write
  say raw VTX ntx
}
act set_small {
  shares held_m nb nr sx vd vroom
  when sx == held_m { held_m = 99999 }
  do v_small
  walk j from 0 to nb { VR[j] = VB[j] }
  nr = nb
  do str
}
act hold_m {  ; the multiples 1 .. 11 of slot mm, held (once per modulus)
  shares held_m mm na nb nr sx vroom
  local w
  when held_m != mm {
    w = vroom + 2
    sx = mm  do ldb
    walk j from 0 to nb { MV[w + j] = VB[j] }
    ML[1] = nb
    walk k from 2 to 12 {
      walk j from 0 to ML[k - 1] { VA[j] = MV[w * (k - 1) + j] }
      na = ML[k - 1]
      do v_add
      walk j from 0 to nr { MV[w * k + j] = VR[j] }
      ML[k] = nr
    }
    held_m = mm
  }
}
act cmp_m {  ; co: 1 if VA comes before multiple k of the modulus, else 0
  shares co mk na vroom
  local w j
  w = vroom + 2
  co = 0
  when na < ML[mk] { co = 1 } else when na == ML[mk] {
    walk t from 0 to na {
      j = na - 1 - t
      when PS[VA[j]] < PS[MV[w * mk + j]] { co = 1  close }
      when PS[VA[j]] > PS[MV[w * mk + j]] { close }
    }
  }
}
act mod_m {  ; VA := VA mod the held modulus: from the top band down, what remains a lap up plus the band, less the
  ; largest multiple that goes (found by comparing from the top), taken once
  shares co mk na nb nr vroom
  local nw j lo hi w
  w = vroom + 2
  walk j0 from 0 to na { VW[j0] = VA[j0] }
  nw = na
  na = 0
  walk k from 0 to nw {
    j = nw - 1 - k
    walk m from 0 to na { VA[na - m] = VA[na - 1 - m] }
    VA[0] = VW[j]
    na += 1
    walk { close when na == 0  close when VA[na - 1] != PC[0]  na -= 1 }
    ; the largest multiple not past VA: 0 .. 11, by halving
    lo = 0
    hi = 11
    walk {
      close when lo >= hi
      mk = (lo + hi + 1) / 2
      do cmp_m
      when co == 1 { hi = mk - 1 } else { lo = mk }
    }
    when lo > 0 {
      walk j0 from 0 to ML[lo] { VB[j0] = MV[w * lo + j0] }
      nb = ML[lo]
      do v_take
      walk j0 from 0 to nr { VA[j0] = VR[j0] }
      na = nr
    }
  }
}
act mulmod {
  shares co held_m m1 m2 mk mm mr na nb nq nr sx vo vroom
  do hold_m
  sx = m1  do lda
  sx = m2  do ldb
  do v_times
  do v_ra
  do mod_m
  walk j from 0 to na { VR[j] = VA[j] }
  nr = na
  sx = mr  do str
}
act addv {
  shares m1 m2 mr na nb nr sx vroom
  sx = m1  do lda
  sx = m2  do ldb
  do v_add
  sx = mr  do str
}
act subv {
  shares m1 m2 mr na nb nr sx vroom
  sx = m1  do lda
  sx = m2  do ldb
  do v_take
  sx = mr  do str
}
act divs {  ; slot mr := m1 / m2, slot md := m1 mod m2
  shares m1 m2 md mr na nb nq nr sx vo vroom
  sx = m1  do lda
  sx = m2  do ldb
  do v_divmod
  sx = md  do str
  walk j from 0 to nq { VR[j] = VQ[j] }
  nr = nq
  sx = mr  do str
}
act same_slot {
  shares s1 s2 ss vroom
  ss = 0
  when PL[s1] == PL[s2] {
    ss = 1
    walk j from 0 to PL[s1] { when PV[vroom * s1 + j] != PV[vroom * s2 + j] { ss = 0  close } }
  }
}
act cpy {  ; slot c2 := slot c1
  shares c1 c2 vroom
  walk j from 0 to PL[c1] { PV[vroom * c2 + j] = PV[vroom * c1 + j] }
  PL[c2] = PL[c1]
}
act powmod {  ; slot pr := pb ^ pe mod pm; uses slots tb .. tb + 14
  shares c1 c2 co held_m m1 m2 mk mm mr na nb nq nr pb pe pm pr sx tb vd vo vroom
  local e0 j b4
  ; b^0 = 1 (mod m), b^d = b^(d-1) * b
  sx = tb  vd = 1  do set_small
  walk d from 1 to 12 { m1 = tb + d - 1  m2 = pb  mm = pm  mr = tb + d  do mulmod }
  m1 = tb  m2 = tb  mm = pm  mr = tb + 12  do mulmod
  ; the result in slot tb + 12; the exponent's bands from the top
  e0 = PL[pe]
  walk k from 0 to e0 {
    j = e0 - 1 - k
    b4 = tb + 13
    ; r^2, r^4 (kept), r^8, r^12
    m1 = tb + 12  m2 = tb + 12  mm = pm  mr = tb + 12  do mulmod
    m1 = tb + 12  m2 = tb + 12  mm = pm  mr = b4  do mulmod
    m1 = b4  m2 = b4  mm = pm  mr = tb + 14  do mulmod
    m1 = tb + 14  m2 = b4  mm = pm  mr = tb + 12  do mulmod
    ; times b to the band
    m1 = tb + 12  m2 = tb + PS[PV[vroom * pe + j]]  mm = pm  mr = tb + 12  do mulmod
  }
  c1 = tb + 12  c2 = pr  do cpy
}
