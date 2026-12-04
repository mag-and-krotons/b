; know: what a node knows of a text, read on the structure (band.b) against everything it holds. Around each position
; the 4 symbols arriving and the 4 leaving (half a lap away) are walked, then 3, 2, 1; the position is read at the
; longest walk that closes in what is held. Known: one symbol stands there, and it is the symbol. New: no walk closes,
; the text departs from all that is held. A text read stands in what is held from then on.
;
;   know_start     kncap -> an empty index, room for kncap positions
;   know_hold      KNT -> every position of KNT stands in what is held
;   know_read      KNT -> knn (symbols), knk (known), knd (new); then KNT stands in what is held
use "band.b"

whole KNT u8         ; the text
whole KNH u64       ; the index: a key (the walk's length and its two remainders, hashed), and the symbols met there
whole KNM u64

act know_start {
  shares kncap knc knmask knshift
  c = 1024
  knshift = 54
  walk { close when c >= 2 * 4 * kncap + 2  c = c * 2  knshift -= 1 }
  knmask = c - 1
  knc = 0
  make KNH c
  make KNM 5 * c
}

whole KNH2 u64
whole KNM2 u64

act know_regrow {  ; twice the room, every key where it now goes
  shares knmask knshift
  c = 2 * (knmask + 1)
  make KNH2 c
  make KNM2 5 * c
  knshift -= 1
  knmask = c - 1
  walk q from 0 to #KNH {
    when KNM[5 * q] != 0 {
      s = (KNH[q] * 0x9e3779b97f4a7c15) >> knshift
      walk { close when KNM2[5 * s] == 0  s = (s + 1) & knmask }
      KNH2[s] = KNH[q]
      walk j from 0 to 5 { KNM2[5 * s + j] = KNM[5 * q + j] }
    }
  }
  swap KNH KNH2
  swap KNM KNM2
}

act know_key {  ; knkey: walks of knw around position knt of KNT
  shares bd bv knkey knt knw w0 w1 w2 w3
  w0 = 0  w1 = 0  w2 = 0  w3 = 0
  walk d from 1 to knw + 1 { when knt >= d { bv = KNT[knt - d]  bd = d  do bstep } }
  a0 = w0  a1 = w1  a2 = w2  a3 = w3
  w0 = 0  w1 = 0  w2 = 0  w3 = 0
  walk d from 1 to knw + 1 { when knt + d < #KNT { bv = 0 - KNT[knt + d]  bd = d  do bstep } }
  h = 1469598103934665603
  h = (h ^ knw) * 1099511628211
  h = (h ^ a0) * 1099511628211
  h = (h ^ a1) * 1099511628211
  h = (h ^ a2) * 1099511628211
  h = (h ^ a3) * 1099511628211
  h = (h ^ w0) * 1099511628211
  h = (h ^ w1) * 1099511628211
  h = (h ^ w2) * 1099511628211
  h = (h ^ w3) * 1099511628211
  knkey = h
}

act know_slot {  ; kns: knkey's slot (or the empty one where it would go); knf: it is there
  shares knf knkey knmask kns knshift
  kns = (knkey * 0x9e3779b97f4a7c15) >> knshift
  knf = 0
  walk {
    close when KNM[5 * kns] == 0
    when KNH[kns] == knkey { knf = 1  close }
    kns = (kns + 1) & knmask
  }
}

act know_put {  ; position knt of KNT stands at walks of knw
  shares knc knf knkey knmask kns knt knw
  when 2 * (knc + 1) >= knmask + 1 { do know_regrow }
  do know_key
  do know_slot
  when knf == 0 { KNH[kns] = knkey  KNM[5 * kns] = 1  knc += 1 }
  x = KNT[knt]
  KNM[5 * kns + 1 + (x >> 6)] = KNM[5 * kns + 1 + (x >> 6)] | (1 << (x & 63))
}

act know_hold {
  shares knt knw
  walk k from 1 to 5 {
    knw = k
    walk p from 0 to #KNT { knt = p  do know_put }
  }
}

act know_read {
  shares knd knf knk knkey knn kns knt knw
  knn = #KNT
  knk = 0
  knd = 0
  walk p from 0 to #KNT {
    hit = 0
    walk lv from 0 to 4 {
      next when hit == 1
      knw = 4 - lv
      knt = p
      do know_key
      do know_slot
      when knf == 1 {
        hit = 1
        x = KNT[p]
        m = 0
        walk q from 1 to 5 { v = KNM[5 * kns + q]  walk { close when v == 0  v = v & (v - 1)  m += 1 } }
        when m == 1 and (KNM[5 * kns + 1 + (x >> 6)] >> (x & 63)) & 1 == 1 { knk += 1 }
      }
    }
    when hit == 0 { knd += 1 }
    ; the positions whose walks are complete now stand in what is held
    walk k from 1 to 5 { when p >= k { knw = k  knt = p - k  do know_put } }
  }
  ; and the last k positions, whose walks of k end with the text
  walk k from 1 to 5 {
    knw = k
    walk q from 0 to k { when q < #KNT { knt = #KNT - 1 - q  do know_put } }
  }
}
