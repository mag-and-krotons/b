; ask: where a query stands in what a node holds, read on the structure (band.b) as know.b reads. Every position of
; every held text stands where its walks close (the 4 symbols arriving and the 4 leaving, half a lap away, then 3, 2,
; 1); a query's position is read at the longest walk that closes, and that gives the place it stands: a source and a
; position in it. Where the query's positions stand one after another in one place, the query stands there; what
; follows that place in the held text is the answer. Nothing is searched: each position is one walk closing or not.
;
;   ask_start      akcap (symbols), aknsrc (sources) -> an empty index of places
;   ask_hold       KNT (source aksrc) -> its text in AT, its positions standing in the index (the first place kept)
;   ask_read       KNT (the query) -> AKR, AKG (per position: how many stand one after another ending there, and
;                  where in AT), akrun, akg, akend (the longest such part: its length, where its last symbol stands,
;                  and its position in the query), akread (symbols that stand somewhere)
use "know.b"

whole AKH u64       ; a key (as know_key's)
whole AKV u64       ; the place: where in AT, plus 1 (0: empty)
whole AT u8         ; every held text, one after another, a 0 between
whole ASB u64       ; where each source begins in AT
whole AKR u64       ; per position of the query: how many symbols stand one after another, ending there (0: none)
whole AKG u64       ; per position of the query: where in AT it stands
whole AH u64        ; arrivals: per key of 4 symbols arriving (hashed), the last place in AT they arrive at, plus 1
whole AHK u64       ;   the key there
whole ANX u32       ; per place in AT: the place before it where the same 4 symbols arrive, plus 1 (0: none)
whole ANS u8        ; the query and the answer so far
whole AN2 u8
whole APS u64       ; where the answer passed to another place: after how many of its symbols, and the place
whole APG u64

act ask_start {
  shares akat akcap akmask akshift aknsrc
  c = 1024
  akshift = 54
  walk { close when c >= 2 * 4 * akcap + 2  c = c * 2  akshift -= 1 }
  akmask = c - 1
  make AKH c
  make AKV c
  make AT akcap + aknsrc + 1
  make ASB aknsrc + 1
  make AH c
  make AHK c
  make ANX akcap + aknsrc + 1
  akat = 0
}

act ask_slot {  ; aks: knkey's slot; akf: it is there
  shares akf akmask aks akshift knkey
  aks = (knkey * 0x9e3779b97f4a7c15) >> akshift
  akf = 0
  walk {
    close when AKV[aks] == 0
    when AKH[aks] == knkey { akf = 1  close }
    aks = (aks + 1) & akmask
  }
}

act ask_hold {  ; KNT, source aksrc: appended to AT, and its positions stand in the index (the first place kept)
  shares afrom akat akf akkey aks aksrc aq knkey knt knw
  ASB[aksrc] = akat
  walk p from 0 to #KNT { AT[akat + p] = KNT[p] }
  walk k from 1 to 5 {
    knw = k
    walk p from 0 to #KNT {
      knt = p
      do know_key
      do ask_slot
      when akf == 0 { AKH[aks] = knkey  AKV[aks] = akat + p + 1 }
    }
  }
  ; every place whose 4 arriving symbols are all this text's: chained to the last place they arrived at before
  walk p from 4 to #KNT {
    aq = akat + p
    afrom = 1
    do ask_arrive
    do ask_aslot
    when AH[aks] != 0 { ANX[aq] = AH[aks] }
    AH[aks] = aq + 1
    AHK[aks] = akkey
  }
  akat += #KNT + 1
}

act ask_arrive {  ; akkey: the 4 symbols arriving at place aq, of AT (afrom 1) or ANS (afrom 2), walked on the structure
  shares afrom akkey aq bd bv w0 w1 w2 w3
  w0 = 0  w1 = 0  w2 = 0  w3 = 0
  walk d from 1 to 5 {
    when afrom == 1 { bv = AT[aq - d] } else { bv = ANS[aq - d] }
    bd = d
    do bstep
  }
  h = 1469598103934665603
  h = (h ^ w0) * 1099511628211
  h = (h ^ w1) * 1099511628211
  h = (h ^ w2) * 1099511628211
  h = (h ^ w3) * 1099511628211
  akkey = h
}

act ask_aslot {  ; aks: akkey's slot among the arrivals (empty: AH 0)
  shares akkey akmask aks akshift
  aks = (akkey * 0x9e3779b97f4a7c15) >> akshift
  walk {
    close when AH[aks] == 0
    close when AHK[aks] == akkey
    aks = (aks + 1) & akmask
  }
}

act ask_follow {  ; ANS (the query) -> ANS with up to aklen more symbols, each the next symbol at the place where all
  ; said so far stands longest: every place the last 4 symbols arrive at, each walked back as far as it agrees. The
  ; place followed is kept while none agrees longer; akpass places where the answer passed elsewhere (in APS, APG)
  shares afrom akfrom akkey aklen akpass aks aq
  n0 = #ANS
  make AN2 n0 + aklen
  walk j from 0 to n0 { AN2[j] = ANS[j] }
  swap ANS AN2
  e = n0
  g = 0
  akpass = 0
  akfrom = 0
  make APS aklen + 1
  make APG aklen + 1
  walk {
    close when e >= n0 + aklen or e < 4
    aq = e
    afrom = 2
    do ask_arrive
    do ask_aslot
    best = 0
    bestn = 0
    c = AH[aks]
    when AHK[aks] != akkey { c = 0 }
    walk {
      close when c == 0
      q = c - 1
      when AT[q] != 0 {
        m = 4
        walk { close when m >= e or m >= q or m >= 4096  close when AT[q - m - 1] == 0 or AT[q - m - 1] != ANS[e - m - 1]  m += 1 }
        when m > bestn or (m == bestn and q == g + 1) { best = q + 1  bestn = m }
      }
      c = ANX[q]
    }
    close when best == 0
    q = best - 1
    when e == n0 { akfrom = q }
    when e > n0 and q != g + 1 { APS[akpass] = e - n0  APG[akpass] = q  akpass += 1 }
    ANS[e] = AT[q]
    g = q
    e += 1
  }
  make AN2 e
  walk j from 0 to e { AN2[j] = ANS[j] }
  swap ANS AN2
}


act ask_read {  ; the query in KNT. Standing at a place, one step ahead: the next symbol is the held text's next, or the
  ; query departs there. Departed, its position is read on the structure (the longest walk that closes); standing anew,
  ; one step back as far as the query and the held text agree.
  shares akend akf akg akread akrun aks knkey knt knw
  akrun = 0
  akend = 0
  akg = 0
  akread = 0
  srun = 0
  g = 0
  make AKR #KNT + 1
  make AKG #KNT + 1
  walk p from 0 to #KNT {
    ahead = 0
    when srun > 0 and g + 1 < #AT and AT[g + 1] == KNT[p] { ahead = 1  g += 1  srun += 1  akread += 1 }
    when ahead == 0 {
      got = 0
      v = 0
      walk lv from 0 to 4 {
        next when got == 1
        knw = 4 - lv
        knt = p
        do know_key
        do ask_slot
        when akf == 1 { got = 1  v = AKV[aks] }
      }
      srun = 0
      when got == 1 and AT[v - 1] == KNT[p] {
        akread += 1
        g = v - 1
        srun = 1
        walk { close when srun > p or srun > g  close when AT[g - srun] != KNT[p - srun]  srun += 1 }
      }
    }
    AKR[p] = srun
    AKG[p] = g
    when srun > 0 and srun >= akrun { akrun = srun  akg = g  akend = p }
  }
}
