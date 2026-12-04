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
  shares akat akf aks aksrc knkey knt knw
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
  akat += #KNT + 1
}

act ask_read {  ; the query in KNT. Standing at a place, one step ahead: the next symbol is the held text's next, or the
  ; query departs there. Departed, its position is read on the structure (the longest walk that closes); standing anew,
  ; one step back as far as the query and the held text agree.
  shares akend akf akg akread akrun aks knkey knt knw
  akrun = 0
  akend = 0
  akg = 0
  akread = 0
  run = 0
  g = 0
  make AKR #KNT + 1
  make AKG #KNT + 1
  walk p from 0 to #KNT {
    ahead = 0
    when run > 0 and g + 1 < #AT and AT[g + 1] == KNT[p] { ahead = 1  g += 1  run += 1  akread += 1 }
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
      run = 0
      when got == 1 and AT[v - 1] == KNT[p] {
        akread += 1
        g = v - 1
        run = 1
        walk { close when run > p or run > g  close when AT[g - run] != KNT[p - run]  run += 1 }
      }
    }
    AKR[p] = run
    AKG[p] = g
    when run > 0 and run >= akrun { akrun = run  akg = g  akend = p }
  }
}
