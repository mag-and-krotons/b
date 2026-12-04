; rem: a text's remainder against what is held. Every place in what is held (RB, the held texts one after another) is
; reached by the 4 symbols that arrive there, walked on the structure (band.b): for a walk of 4 the remainder is the
; walk itself, exact. A text is read through what is held: at each position, the places its last 4 symbols arrive at;
; standing at one, one step ahead while the held text goes on as the text does; the place it goes on longest from is
; where it stands. The remainder: the parts that stand (where, how long) and the symbols that stand nowhere, as they are.
; The text comes back from what is held and its remainder alone; its name says it came back whole.
;
;   rem_base      RB -> the places reached by each 4 symbols arriving (RAH, RAK, RAN)
;   rem_make      KNT (a text), RB -> RM: its remainder (rm bytes)
;   rem_read      RM (rm bytes), RB -> KNT: the text again
; A remainder: what stands nowhere, then a part, then what stands nowhere, ...: each run of symbols as its length and
; its symbols; each part as its place in RB (plus 1) and its length; 0 for no part: the end. Every number in as few
; bytes as it needs, 7 bits a byte, the lowest first, the top bit saying another follows.
use "know.b"

whole RB u8         ; what is held: the texts, one after another
whole RAH u64       ; per key of 4 arriving symbols: the last place reached by them, plus 1
whole RAK u64       ;   the key
whole RAN u32       ; per place: the place before it reached by the same 4, plus 1 (0: none)
whole RM u8         ; a remainder
whole RX u8         ; a remainder, moved as it grows

act rem_arrive {  ; rkey: the 4 symbols arriving at position rq of RB (rf 1) or KNT (rf 2), walked on the structure
  shares bd bv rf rkey rq w0 w1 w2 w3 z0 z1 z2 z3
  w0 = 0  w1 = 0  w2 = 0  w3 = 0
  walk d from 1 to 5 {
    when rf == 1 { bv = RB[rq - d] } else { bv = KNT[rq - d] }
    bd = d
    do bstep
  }
  h = 1469598103934665603
  h = (h ^ w0) * 1099511628211
  h = (h ^ w1) * 1099511628211
  h = (h ^ w2) * 1099511628211
  h = (h ^ w3) * 1099511628211
  rkey = h
}
act rem_slot {  ; rs: rkey's slot (empty: RAH 0)
  shares rkey rmask rs rshift
  rs = (rkey * 0x9e3779b97f4a7c15) >> rshift
  walk {
    close when RAH[rs] == 0
    close when RAK[rs] == rkey
    rs = (rs + 1) & rmask
  }
}
act rem_base {
  shares bd bv rf rkey rmask rq rs rshift w0 w1 w2 w3 z0 z1 z2 z3
  c = 1024
  rshift = 54
  walk { close when c >= 2 * #RB + 2  c = c * 2  rshift -= 1 }
  rmask = c - 1
  make RAH c
  make RAK c
  make RAN #RB + 1
  rf = 1
  walk q from 4 to #RB {
    rq = q
    do rem_arrive
    do rem_slot
    when RAH[rs] != 0 { RAN[q] = RAH[rs] }
    RAH[rs] = q + 1
    RAK[rs] = rkey
  }
}

act rm_put8 {  ; the number v8 onto RM, 7 bits a byte
  shares rm v8
  when rm + 10 > #RM {
    make RX 2 * #RM + 64
    walk j from 0 to rm { RX[j] = RM[j] }
    swap RM RX
  }
  v = v8
  walk {
    when v < 128 { RM[rm] = v  rm += 1  close }
    RM[rm] = (v & 127) | 128
    rm += 1
    v = v >> 7
  }
}
act rm_get {  ; rv: the number at RM[rq0], rq0 past it; rbad 1 if it runs past rm
  shares rbad rm rq0 rv
  rv = 0
  sh = 0
  walk {
    when rq0 >= rm or sh > 63 { rbad = 1  close }
    c = RM[rq0]
    rq0 += 1
    rv = rv | ((c & 127) << sh)
    close when c < 128
    sh += 7
  }
}

act rem_make {
  shares bd bv rf rkey rm rmask rq rs rshift v8 w0 w1 w2 w3 z0 z1 z2 z3
  local n p lit best bestq c q len tries
  n = #KNT
  make RM 64
  rm = 0
  p = 0
  lit = 0
  walk {
    close when p >= n
    best = 0
    bestq = 0
    when p >= 4 and #RB > 0 {
      rf = 2  rq = p  do rem_arrive
      do rem_slot
      c = 0
      when RAK[rs] == rkey { c = RAH[rs] }
      ; the places these 4 arrive at, the latest first (as many as a lap of laps: 144)
      tries = 0
      walk {
        close when c == 0 or tries >= 144
        q = c - 1
        len = 0
        walk { close when p + len >= n or q + len >= #RB  close when RB[q + len] != KNT[p + len]  len += 1 }
        when len > best { best = len  bestq = q }
        c = RAN[q]
        tries += 1
      }
    }
    ; a part pays for itself from a lap on
    when best >= 12 {
      v8 = p - lit  do rm_put8
      walk j from lit to p {
        when rm + 1 > #RM {
          make RX 2 * #RM + 64
          walk i from 0 to rm { RX[i] = RM[i] }
          swap RM RX
        }
        RM[rm] = KNT[j]
        rm += 1
      }
      v8 = bestq + 1  do rm_put8
      v8 = best  do rm_put8
      p += best
      lit = p
    } else { p += 1 }
  }
  v8 = n - lit  do rm_put8
  walk j from lit to n {
    when rm + 1 > #RM {
      make RX 2 * #RM + 64
      walk i from 0 to rm { RX[i] = RM[i] }
      swap RM RX
    }
    RM[rm] = KNT[j]
    rm += 1
  }
  v8 = 0  do rm_put8
}

act rem_read {  ; KNT: the text RM (rm bytes) says, against RB; rok 0 if RM is not a remainder against it
  shares rbad rm rok rq0 rv
  local n t a pl ln
  rbad = 0
  ; its length first: the runs and the parts
  n = 0
  rq0 = 0
  walk {
    do rm_get  a = rv
    when rbad == 1 or a > rm - rq0 { rbad = 1  close }
    n += a
    rq0 += a
    do rm_get  pl = rv
    close when rbad == 1 or pl == 0
    do rm_get  ln = rv
    when rbad == 1 or pl - 1 + ln > #RB { rbad = 1  close }
    n += ln
  }
  rok = 1 - rbad
  make KNT n
  when rok == 1 {
    t = 0
    rq0 = 0
    walk {
      do rm_get  a = rv
      walk j from 0 to a { KNT[t + j] = RM[rq0 + j] }
      t += a
      rq0 += a
      do rm_get  pl = rv
      close when pl == 0
      do rm_get  ln = rv
      walk j from 0 to ln { KNT[t + j] = RB[pl - 1 + j] }
      t += ln
    }
  }
}
