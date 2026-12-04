; grow: a text read on the structure against a whole that grows as it reads. As closure.b: around each position the
; k symbols arriving and the k leaving (half a lap away) are walked (band.b), and the position is read as the symbols
; standing where its walks close, at the longest k that closes (K first, down to 1). Here the whole is what is held and,
; as the reading goes on, the text itself: once position p's walks of k are complete (the reading has passed p + k),
; p stands in the whole at k. Nothing stands in the whole before it is read.
;
;   grow WHOLE TEXT K       (WHOLE may be empty: the text read against itself alone)
use "band.b"

whole WH u8
whole TX u8
whole KH u64        ; the whole's index: a key (k and the two remainders, hashed) and the symbols met there (4 words)
whole KM u64
whole ARG u8
whole ARG0 u8

act arg0 {
  make ARG0 #ARG + 1
  walk i from 0 to #ARG { ARG0[i] = ARG[i] }
  ARG0[#ARG] = 0
}

act key_at {  ; key: walks of kw around position t of WH (F 1) or TX (F 2): k and the two remainders, hashed
  shares F bd bv key kw t w0 w1 w2 w3
  n = #WH
  when F == 2 { n = #TX }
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
    when t + d < n {
      when F == 1 { bv = 0 - WH[t + d] } else { bv = 0 - TX[t + d] }
      bd = d
      do bstep
    }
  }
  key = 1469598103934665603
  key = (key ^ kw) * 1099511628211
  key = (key ^ a0) * 1099511628211
  key = (key ^ a1) * 1099511628211
  key = (key ^ a2) * 1099511628211
  key = (key ^ a3) * 1099511628211
  key = (key ^ w0) * 1099511628211
  key = (key ^ w1) * 1099511628211
  key = (key ^ w2) * 1099511628211
  key = (key ^ w3) * 1099511628211
}

act slot_of {
  shares key kfound kmask ks kshift
  ks = (key * 0x9e3779b97f4a7c15) >> kshift
  kfound = 0
  walk {
    close when KM[5 * ks] == 0
    when KH[ks] == key { kfound = 1  close }
    ks = (ks + 1) & kmask
  }
}

act hold {  ; the symbol x stands where key closes
  shares key kfound ks x
  do slot_of
  when kfound == 0 { KH[ks] = key  KM[5 * ks] = 1 }
  KM[5 * ks + 1 + (x >> 6)] = KM[5 * ks + 1 + (x >> 6)] | (1 << (x & 63))
}

name ARG from arg 1
do arg0
take WH from path ARG0
name ARG from arg 2
do arg0
take TX from path ARG0
name ARG from arg 3
kmax = 0
walk i from 0 to #ARG { kmax = kmax * 10 + ARG[i] - 48 }

cap = 1024
kshift = 54
walk { close when cap >= 2 * kmax * (#WH + #TX) + 2  cap = cap * 2  kshift -= 1 }
kmask = cap - 1
make KH cap
make KM 5 * cap

; what is held, at every k
F = 1
walk k from 1 to kmax + 1 {
  kw = k
  walk t from 0 to #WH {
    do key_at
    x = WH[t]
    do hold
  }
}

; the text, in order: read each position, then let the positions whose walks are now complete stand in the whole
read = 0
truth = 0
single = 0
single_right = 0
met_total = 0
walk t from 0 to #TX {
  F = 2
  got = 0
  walk lv from 0 to kmax {
    next when got == 1
    kw = kmax - lv
    do key_at
    do slot_of
    when kfound == 1 {
      got = 1
      read += 1
      x = TX[t]
      hit = (KM[5 * ks + 1 + (x >> 6)] >> (x & 63)) & 1
      truth += hit
      m = 0
      walk q from 1 to 5 {
        v = KM[5 * ks + q]
        walk { close when v == 0  v = v & (v - 1)  m += 1 }
      }
      met_total += m
      when m == 1 { single += 1  single_right += hit }
    }
  }
  ; position p = t - k has its walks of k complete now: it stands in the whole at k
  tt = t
  walk k from 1 to kmax + 1 {
    when tt >= k {
      t = tt - k
      kw = k
      do key_at
      x = TX[t]
      do hold
    }
  }
  t = tt
}
say #TX, " symbols read against ", #WH, " held, the whole growing as it reads, walks of ", kmax, " down to 1:\n"
say "  read (a walk closed) at ", read, " (", 1000 * read / #TX, " per thousand)\n"
when read > 0 {
  say "  the symbol among those met at ", truth, " (", 1000 * truth / read, " per thousand of those read), "
  say met_total * 100 / read, " / 100 symbols met on average\n"
  say "  one symbol met at ", single, "; it is the symbol at ", single_right
  when single > 0 { say " (", 1000 * single_right / single, " per thousand)" }
  say "\n  not read (no walk closes: the text departs from all it holds): ", #TX - read, "\n"
}
