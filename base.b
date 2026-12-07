; base: values held on the structure. A position on the band is its place (of 3) and its quarter (of 4) together,
; closing at 12: held as one pair, place | quarter << 2. A value is positions band upon band, the lowest first: each
; closing of a band carries one lap onto the next. Nothing here is binary arithmetic on the values: every operation
; is taken from the band by walking it, from home. The room for values is made once; every operation works in it.
;
;   base_start                     the band walked: its positions, the step, the tables of adding, of times, of rest
;   Values: VA (na bands), VB (nb), VR (nr), each the lowest band first, no top band at home; room for 64 bands
;   v_add      VR := VA + VB                    v_take     VR := VA - VB (VA not below VB): the rest of the lap added
;   v_times    VR := VA * VB                    v_order    vo: 0 if VA comes before VB, 1 the same, 2 after
;   v_small    VB := the value vd steps from home (vd < 12)
;   v_ra v_rb  VA := VR, VB := VR               v_ab       VB := VA
;   base_room  the room for values made vroom bands (base_start makes 64)
;   v_divmod   VQ := VA / VB (nq bands), VR := VA mod VB (VB not at home): from the top band down, what remains a lap
;              up plus the band, VB taken away as often as it goes (fewer than 12 times)
;   v_read     VA := the value written in decimal in VTX[0 .. ntx)
;   v_write    VTX[0 .. ntx) := VA written in decimal

whole PC u8         ; per n of the walk from home (0 .. 11): the pair there
whole PS u8         ; per pair: how many steps from home it stands (the order of the band)
whole ST u8         ; per pair: the next pair, and 16 if the step comes home (a lap)
whole AT u8         ; per pair a, pair b (a * 16 + b): a walked b's steps on: the pair, and 16 if it passed home
whole MT u8         ; per pair a, pair b: b walked a's times from home: the pair, and its laps, as a pair, * 16
whole RT u8         ; per pair: the pair that brings it home (its rest of the lap)
whole VA u8
whole VB u8
whole VR u8
whole VW u8         ; a value being worked: a product, a dividend
whole VQ u8         ; a quotient, band by band
whole VTX u8        ; a value written in decimal
whole VD u8         ; decimal digits, lowest first

act base_start {  ; the band, walked once from home: everything after is read from it
  shares na nb nr
  local c p q a b s s0 t r passed lp
  make PC 12
  make PS 16
  make ST 16
  make AT 256
  make MT 256
  make RT 16
  make VA 64
  make VB 64
  make VR 64
  make VW 130
  make VQ 64
  make VTX 160
  make VD 160
  na = 0  nb = 0  nr = 0
  p = 0
  q = 0
  walk n from 0 to 12 {
    c = p | (q << 2)
    PC[n] = c
    PS[c] = n
    when p == 2 { p = 0 } else { p += 1 }
    when q == 3 { q = 0 } else { q += 1 }
  }
  ; the step: the next on the walk; home again is a lap
  walk n from 0 to 12 {
    when n == 11 { ST[PC[n]] = PC[0] | 16 } else { ST[PC[n]] = PC[n + 1] }
  }
  ; adding: from a, as many steps as b stands from home
  walk ia from 0 to 12 {
    walk ib from 0 to 12 {
      a = PC[ia]
      b = PC[ib]
      s = a
      passed = 0
      t = PC[0]
      walk {
        close when t == b
        s0 = ST[s]
        when s0 >= 16 { passed = 16 }
        s = s0 & 15
        t = ST[t] & 15
      }
      AT[a * 16 + b] = s | passed
    }
  }
  ; times: b walked from home as many times as a stands from home; each time it passes home, its laps one step on
  walk ia from 0 to 12 {
    walk ib from 0 to 12 {
      a = PC[ia]
      b = PC[ib]
      s = PC[0]
      lp = PC[0]
      t = PC[0]
      walk {
        close when t == a
        r = AT[s * 16 + b]
        when r >= 16 { lp = ST[lp] & 15 }
        s = r & 15
        t = ST[t] & 15
      }
      MT[a * 16 + b] = s | (lp << 4)
    }
  }
  ; the rest of the lap: what brings a pair home
  walk ib from 0 to 12 {
    b = PC[ib]
    r = PC[0]
    walk { close when (AT[b * 16 + r] & 15) == PC[0]  r = ST[r] & 15 }
    RT[b] = r
  }
}

act base_room {  ; values of up to vroom bands; a product of two of them fits
  shares vroom
  make VA 2 * vroom + 2
  make VB 2 * vroom + 2
  make VR 2 * vroom + 2
  make VW 2 * vroom + 2
  make VQ 2 * vroom + 2
  make VTX 3 * vroom + 8
  make VD 3 * vroom + 8
}

act v_trim {  ; nr: no top band of VR at home
  shares nr
  walk { close when nr == 0  close when VR[nr - 1] != PC[0]  nr -= 1 }
}
act v_ra {
  shares na nr
  walk j from 0 to nr { VA[j] = VR[j] }
  na = nr
}
act v_rb {
  shares nb nr
  walk j from 0 to nr { VB[j] = VR[j] }
  nb = nr
}
act v_ab {
  shares na nb
  walk j from 0 to na { VB[j] = VA[j] }
  nb = na
}

act v_add {
  shares na nb nr
  local n lap a b r s0
  n = na
  when nb > n { n = nb }
  lap = 0
  walk j from 0 to n {
    a = PC[0]  when j < na { a = VA[j] }
    b = PC[0]  when j < nb { b = VB[j] }
    r = AT[a * 16 + b]
    ; the lap from the band below: one step more (a band's sum passes home once at most)
    when lap == 1 {
      s0 = ST[r & 15]
      when s0 >= 16 { r = (s0 & 15) | 16 } else { r = (s0 & 15) | (r & 16) }
    }
    VR[j] = r & 15
    lap = r >> 4
  }
  nr = n
  when lap == 1 { VR[n] = PC[1]  nr = n + 1 }
  do v_trim
}

act v_take {  ; VA - VB: each band, b taken as its rest of the lap added; no lap passed: one owed to the band above
  shares na nb nr
  local owe a b r s0
  owe = 0
  walk j from 0 to na {
    a = VA[j]
    b = PC[0]  when j < nb { b = VB[j] }
    ; what is owed from below is taken first: one more of b's steps (b home again: a whole lap, owed above)
    when owe == 1 {
      s0 = ST[b]
      b = s0 & 15
      owe = s0 >> 4
    }
    r = AT[a * 16 + RT[b]]
    ; b at home takes nothing: no lap needed
    when b == PC[0] { r = a | 16 }
    VR[j] = r & 15
    when (r >> 4) == 0 { owe = 1 }
  }
  nr = na
  do v_trim
}

act v_times {  ; band by band: a's band times b's band, its laps carried, all added in
  shares na nb nr
  local r lap s0 t k
  walk j from 0 to na + nb + 1 { VW[j] = PC[0] }
  walk i from 0 to na {
    lap = PC[0]
    walk j from 0 to nb {
      r = MT[VA[i] * 16 + VB[j]]
      ; what stands at i + j, plus this band's product, plus the lap from below
      t = AT[VW[i + j] * 16 + (r & 15)]
      s0 = AT[(t & 15) * 16 + lap]
      VW[i + j] = s0 & 15
      ; the laps carried on: the product's (a pair), one step on for each closing passed in adding (it stays within
      ; a band: never more than 11)
      lap = r >> 4
      when t >= 16 { lap = ST[lap] & 15 }
      when s0 >= 16 { lap = ST[lap] & 15 }
    }
    ; the last lap into the band above, and on while it closes
    k = i + nb
    walk {
      close when lap == PC[0]
      t = AT[VW[k] * 16 + lap]
      VW[k] = t & 15
      lap = PC[0]
      when t >= 16 { lap = PC[1] }
      k += 1
    }
  }
  nr = na + nb + 1
  walk j from 0 to nr { VR[j] = VW[j] }
  do v_trim
}

act v_order {
  shares na nb vo
  local j
  vo = 1
  when na < nb { vo = 0 } else when na > nb { vo = 2 } else {
    walk k from 0 to na {
      j = na - 1 - k
      when PS[VA[j]] < PS[VB[j]] { vo = 0  close }
      when PS[VA[j]] > PS[VB[j]] { vo = 2  close }
    }
  }
}

act v_small {  ; VB := the value vd steps from home (vd < 12): one band, or none for home
  shares nb vd
  VB[0] = PC[vd]
  nb = 1
  when vd == 0 { nb = 0 }
}

act v_read {  ; the decimal digits in VTX, each: the value so far times ten, and the digit added
  shares na nb nr ntx vd
  na = 0
  walk q from 0 to ntx {
    c = VTX[q]
    close when c < 48 or c > 57
    vd = 10  do v_small
    do v_times
    do v_ra
    vd = c - 48  do v_small
    do v_add
    do v_ra
  }
}

act v_write {  ; VA in decimal: divided by ten again and again, each time from the top band down (what remains, a
  ; lap up, plus the band; ten taken away as often as it goes, fewer than 12 times); the remainders are the digits
  shares na nb nr ntx vd vo
  local nd g dg nw nq
  nd = 0
  ; the dividend, in VW
  walk j from 0 to na { VW[j] = VA[j] }
  nw = na
  walk {
    na = 0
    walk k from 0 to nw {
      j = nw - 1 - k
      ; the remainder (VA) a lap up, and band j in its place
      walk m from 0 to na { VA[na - m] = VA[na - 1 - m] }
      VA[0] = VW[j]
      na += 1
      walk { close when na == 0  close when VA[na - 1] != PC[0]  na -= 1 }
      g = PC[0]
      walk {
        vd = 10  do v_small
        do v_order
        close when vo == 0
        do v_take
        do v_ra
        g = ST[g] & 15
      }
      VQ[j] = g
    }
    dg = 0
    when na > 0 { dg = PS[VA[0]] }
    VD[nd] = 48 + dg
    nd += 1
    ; the quotient is the next dividend
    nq = nw
    walk { close when nq == 0  close when VQ[nq - 1] != PC[0]  nq -= 1 }
    walk j from 0 to nq { VW[j] = VQ[j] }
    nw = nq
    close when nw == 0
  }
  walk k from 0 to nd { VTX[k] = VD[nd - 1 - k] }
  ntx = nd
}

act v_divmod {  ; VQ := VA / VB (nq bands), VR := VA mod VB; VB is kept
  shares na nb nq nr vo
  local nw g j
  walk j0 from 0 to na { VW[j0] = VA[j0] }
  nw = na
  na = 0
  walk k from 0 to nw {
    j = nw - 1 - k
    ; what remains (VA), a lap up, and band j in its place
    walk m from 0 to na { VA[na - m] = VA[na - 1 - m] }
    VA[0] = VW[j]
    na += 1
    walk { close when na == 0  close when VA[na - 1] != PC[0]  na -= 1 }
    g = PC[0]
    walk {
      do v_order
      close when vo == 0
      do v_take
      do v_ra
      g = ST[g] & 15
    }
    VQ[j] = g
  }
  nq = nw
  walk { close when nq == 0  close when VQ[nq - 1] != PC[0]  nq -= 1 }
  walk j0 from 0 to na { VR[j0] = VA[j0] }
  nr = na
}
