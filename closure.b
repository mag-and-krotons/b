; closure: a text read on the structure. Every symbol is a step, its value its own number. Around each position t two
; walks: the k symbols arriving before it, the d-th turned by zeta^d, and the k leaving after it, turned the same way
; and taken half a lap away (pi: negated). Their two remainders, exact (band.b), are where t stands in the walk. The
; whole is indexed by them: at each pair of remainders, which symbols stood there. A text is read by asking, at each
; of its positions, which symbols stand where its own walks close in the whole. Nothing is counted: a symbol is read
; where its walks close.
;
;   closure WHOLE TEXT K      walks of K symbols first, then shorter, down to 1: each position read at the longest
;                             walk that closes. Up to 4, a walk's remainder is its stretch alone; from 5, stretches fold
use "band.b"

whole WH u8         ; the whole
whole TX u8         ; the text read
whole KH u64        ; the index: a key (the two remainders, hashed) and the symbols met there, 4 words of 64 bits
whole KM u64
whole RD u8         ; per position of the text: read already
whole ARG u8
whole ARG0 u8

act arg0 {
  make ARG0 #ARG + 1
  walk i from 0 to #ARG { ARG0[i] = ARG[i] }
  ARG0[#ARG] = 0
}

act key_at {  ; key: the two remainders around position t of the text in F (1: the whole, 2: the text), hashed
  shares F bd bk bv key kw t w0 w1 w2 w3
  w0 = 0  w1 = 0  w2 = 0  w3 = 0
  walk d from 1 to kw + 1 {
    when t >= d {
      when F == 1 { bv = WH[t - d] } else { bv = TX[t - d] }
      bd = d
      do bstep
    }
  }
  a0 = w0  a1 = w1  a2 = w2  a3 = w3
  w0 = 0  w1 = 0  w2 = 0  w3 = 0
  walk d from 1 to kw + 1 {
    n = #WH
    when F == 2 { n = #TX }
    when t + d < n {
      when F == 1 { bv = 0 - WH[t + d] } else { bv = 0 - TX[t + d] }
      bd = d
      do bstep
    }
  }
  key = 1469598103934665603
  key = (key ^ a0) * 1099511628211
  key = (key ^ a1) * 1099511628211
  key = (key ^ a2) * 1099511628211
  key = (key ^ a3) * 1099511628211
  key = (key ^ w0) * 1099511628211
  key = (key ^ w1) * 1099511628211
  key = (key ^ w2) * 1099511628211
  key = (key ^ w3) * 1099511628211
}

act slot_of {  ; ks: the slot of key in the index (an empty one if it is not there); kfound
  shares key kfound kmask ks kshift
  ks = (key * 0x9e3779b97f4a7c15) >> kshift
  kfound = 0
  walk {
    close when KM[5 * ks] == 0
    when KH[ks] == key { kfound = 1  close }
    ks = (ks + 1) & kmask
  }
}

name ARG from arg 1
do arg0
take WH from path ARG0
name ARG from arg 2
do arg0
take TX from path ARG0
name ARG from arg 3
kw = 0
walk i from 0 to #ARG { kw = kw * 10 + ARG[i] - 48 }

; the reading, from the longest walks down: each position is read at the longest walk that closes in the whole
make RD #TX
cap = 1024
kshift = 54
walk { close when cap >= 2 * #WH  cap = cap * 2  kshift -= 1 }
kmask = cap - 1
make KH cap
make KM 5 * cap
closes = 0
truth = 0
single = 0
single_right = 0
met_total = 0
kmax = kw
walk lv from 0 to kmax {
  kw = kmax - lv
  ; the index of the whole, for walks of kw
  walk q from 0 to 5 * cap { KM[q] = 0 }
  F = 1
  walk t from 0 to #WH {
    do key_at
    do slot_of
    when kfound == 0 { KH[ks] = key  KM[5 * ks] = 1 }
    x = WH[t]
    KM[5 * ks + 1 + (x >> 6)] = KM[5 * ks + 1 + (x >> 6)] | (1 << (x & 63))
  }
  ; the positions not yet read
  F = 2
  lc = 0
  lt = 0
  walk t from 0 to #TX {
    next when RD[t] != 0
    do key_at
    do slot_of
    when kfound == 1 {
      RD[t] = 1
      lc += 1
      x = TX[t]
      hit = (KM[5 * ks + 1 + (x >> 6)] >> (x & 63)) & 1
      lt += hit
      m = 0
      walk q from 1 to 5 {
        v = KM[5 * ks + q]
        walk { close when v == 0  v = v & (v - 1)  m += 1 }
      }
      met_total += m
      when m == 1 { single += 1  single_right += hit }
    }
  }
  closes += lc
  truth += lt
  say "  walks of ", kw, ": ", lc, " more read, the symbol among those met at ", lt, "\n"
}
say #TX, " symbols read against a whole of ", #WH, ", walks of ", kmax, " down to 1:\n"
say "  read (a walk closed) at ", closes, " (", 1000 * closes / #TX, " per thousand)\n"
when closes > 0 {
  say "  the symbol among those met at ", truth, " (", 1000 * truth / closes, " per thousand of those read), "
  say met_total * 100 / closes, " / 100 symbols met on average\n"
  say "  one symbol met at ", single, "; it is the symbol at ", single_right
  when single > 0 { say " (", 1000 * single_right / single, " per thousand)" }
  say "\n"
}
