; names: what a name does, simulated before anything is fixed. Nodes hold texts under names; texts are put, changed,
; taken out; nodes meet; what each holds afterwards is looked at. A text is a number (the same number: the same
; symbols); a name is a number; text 0 is nothing.
; The ways of naming tried:
;   0 given        the name the text came with; under a name both hold, texts that differ stay as they are
;   1 given, all   the name the text came with; under a name, every text either holds is kept
;   2 place        a text is called by where it stands in what the node holds (the order it came in)
;   3 content      a text is called by its symbols (the name made from the text)
;   4 stepped      the name the text came with, and how many steps its text has been changed (each change one step
;                  on; taking it out is a change: to nothing); under a name, the one stepped further stands;
;                  stepped as far and different: both kept
;   5 made from    the name the text came with; each text knows what it was made from (a change: from the text it
;                  changed; taking out: a nothing made from it; one made from two: from both); under a name, a text
;                  stands over those it was made from, and over what they were made from; texts neither made from the
;                  other: both kept
; What is looked at, after the meetings:
;   same       the nodes hold the same
;   lost       texts made (put or changed into) that no node holds, and that no node changed or took out itself
;   twice      a text held twice by one node
;   differ     names both nodes hold that call different texts at each
;   unmet      names under which the nodes held different texts and gave nothing
;   back       a text a node changed or took out, held by that node again (not put or changed into by it since)
;   two        names that call more than one text at a node
;   order      for the situation met in two orders: 1 if both orders end holding the same

whole NN u64        ; per node (16 room each): the names, the texts, how many steps each has been changed
whole NT u64
whole NS u64
whole NC u64
whole SN u64        ; the same, as they were when the meeting began
whole ST u64
whole SS u64
whole SC u64
whole MT u64        ; every text made: put, or changed into
whole OUT u64       ; texts a node changed or took out: which node, which text
whole KN u64        ; what was held at the end of the first order
whole KT u64
whole KS u64
whole KC u64
whole FROM u64      ; per text: the text it was made from (0: put, from nothing before it)
whole FROM2 u64     ; and the second, when it was made from two (0: none)
whole STK u64       ; texts still to be looked through

act add {  ; node ak holds text at under name an, stepped as
  shares ak an as at
  NN[16 * ak + NC[ak]] = an
  NT[16 * ak + NC[ak]] = at
  NS[16 * ak + NC[ak]] = as
  NC[ak] += 1
}
act drop_at {  ; node ak no longer holds its entry dq
  shares ak dq
  walk j from dq + 1 to NC[ak] {
    NN[16 * ak + j - 1] = NN[16 * ak + j]
    NT[16 * ak + j - 1] = NT[16 * ak + j]
    NS[16 * ak + j - 1] = NS[16 * ak + j]
  }
  NC[ak] -= 1
}
act offer {  ; what node gf held when the meeting began, given to node gt as the way of naming md says
  shares ak an as at dq gf gt md mf unmet x0 y0
  walk i from 0 to SC[gf] {
    n = SN[16 * gf + i]
    t = ST[16 * gf + i]
    sv = SS[16 * gf + i]
    when md == 4 {
      ; under the same name: the one stepped further stands; as far and different, both
      later = 0
      same = 0
      walk j from 0 to NC[gt] {
        when NN[16 * gt + j] == n {
          when NS[16 * gt + j] > sv { later = 1 }
          when NS[16 * gt + j] == sv and NT[16 * gt + j] == t { same = 1 }
        }
      }
      when later == 0 and same == 0 {
        ; those stepped behind are taken out
        walk {
          dq = 99
          walk j from 0 to NC[gt] { when NN[16 * gt + j] == n and NS[16 * gt + j] < sv { dq = j } }
          close when dq == 99
          ak = gt  do drop_at
        }
        ak = gt  an = n  at = t  as = sv  do add
      }
    } else when md == 5 {
      ; held already, or after it in what it was made into: nothing to give
      skip = 0
      walk j from 0 to NC[gt] {
        when NN[16 * gt + j] == n {
          when NT[16 * gt + j] == t { skip = 1 }
          x0 = t  y0 = NT[16 * gt + j]  do made_from
          when mf == 1 { skip = 1 }
        }
      }
      when skip == 0 {
        ; those it was made from are taken out
        walk {
          dq = 99
          walk j from 0 to NC[gt] {
            when NN[16 * gt + j] == n { x0 = NT[16 * gt + j]  y0 = t  do made_from  when mf == 1 { dq = j } }
          }
          close when dq == 99
          ak = gt  do drop_at
        }
        ak = gt  an = n  at = t  as = 0  do add
      }
    } else {
      has = 0
      named = 0
      walk j from 0 to NC[gt] {
        m = NN[16 * gt + j]
        u = NT[16 * gt + j]
        when md == 0 or md == 1 {
          when m == n { named = 1  when u == t { has = 1 } }
        } else {
          when u == t { has = 1 }
        }
      }
      when has == 0 {
        as = 0
        when md == 0 {
          when named == 1 { unmet += 1 } else { ak = gt  an = n  at = t  do add }
        } else when md == 1 { ak = gt  an = n  at = t  do add }
        else when md == 2 { ak = gt  an = NC[gt]  at = t  do add }
        else { ak = gt  an = t  at = t  do add }
      }
    }
  }
}
act made_from {  ; mf: 1 if text x0 is among what y0 was made from (its makers, their makers, ...)
  shares mf x0 y0
  local c ns
  mf = 0
  ns = 0
  when FROM[y0] != 0 { STK[ns] = FROM[y0]  ns += 1 }
  when FROM2[y0] != 0 { STK[ns] = FROM2[y0]  ns += 1 }
  walk {
    close when ns == 0
    ns -= 1
    c = STK[ns]
    when c == x0 { mf = 1  close }
    when FROM[c] != 0 { STK[ns] = FROM[c]  ns += 1 }
    when FROM2[c] != 0 { STK[ns] = FROM2[c]  ns += 1 }
  }
}
act from_two {  ; at node ek, under name 1, the texts ea and eb become one text et made from both (et 0: taken out)
  shares ak an as at dq ea eb ek et nm no
  local q
  when et == 0 { et = 50 + no }
  FROM[et] = ea
  FROM2[et] = eb
  ; both taken out of the node, the one made from them put in
  walk e from 0 to 2 {
    dq = 99
    walk i from 0 to NC[ek] {
      q = 16 * ek + i
      when NN[q] == 1 and ((e == 0 and NT[q] == ea) or (e == 1 and NT[q] == eb)) { dq = i }
    }
    when dq != 99 {
      OUT[2 * no] = ek
      OUT[2 * no + 1] = NT[16 * ek + dq]
      no += 1
      ak = ek  do drop_at
    }
  }
  ak = ek  an = 1  at = et  as = 0  do add
  when et < 50 { MT[nm] = et  nm += 1 }
}
act meeting {  ; nodes ma and mb meet
  shares gf gt ma mb
  walk j from 0 to 64 { SN[j] = NN[j]  ST[j] = NT[j]  SS[j] = NS[j] }
  walk k from 0 to 4 { SC[k] = NC[k] }
  gf = ma  gt = mb  do offer
  gf = mb  gt = ma  do offer
}
act put {  ; node pk is given text pt under name pn: as each way names it
  shares ak an as at md nm no pk pn pt
  ak = pk  at = pt  as = 0
  when md == 0 or md == 1 or md >= 4 { an = pn } else when md == 2 { an = NC[pk] } else { an = pt }
  do add
  MT[nm] = pt
  nm += 1
  walk o from 0 to no { when OUT[2 * o] == pk and OUT[2 * o + 1] == pt { OUT[2 * o + 1] = 0 } }
}
act change {  ; node ek's text et0 under given name en (place and content: the text et0 held) becomes et (0: out)
  shares ak dq ek en et et0 md nm no
  local q hit
  hit = 99
  walk i from 0 to NC[ek] {
    q = 16 * ek + i
    when (md <= 1 or md == 4) and NN[q] == en and NT[q] == et0 { hit = i }
    when md == 5 and NN[q] == en and (NT[q] == et0 or (et0 == 0 and NT[q] >= 50)) { hit = i }
    when (md == 2 or md == 3) and NT[q] == et0 { hit = i }
  }
  when hit != 99 {
    q = 16 * ek + hit
    OUT[2 * no] = ek
    OUT[2 * no + 1] = NT[q]
    no += 1
    when et != 0 {
      MT[nm] = et
      nm += 1
      walk o from 0 to no { when OUT[2 * o] == ek and OUT[2 * o + 1] == et { OUT[2 * o + 1] = 0 } }
    }
    when md == 4 {
      NT[q] = et
      NS[q] += 1
    } else when md == 5 {
      ; taking out: a nothing, made from the text
      when et == 0 { et = 50 + no }
      FROM[et] = NT[q]
      NT[q] = et
    } else when et == 0 {
      ak = ek  dq = hit  do drop_at
    } else {
      NT[q] = et
      when md == 3 { NN[q] = et }
    }
  }
}
act look {  ; what the nodes hold now, said
  shares md nm nn no unmet
  local same lost twice differ back two hit x y
  same = 1
  walk a from 0 to nn {
    walk b from 0 to nn {
      walk i from 0 to NC[a] {
        hit = 0
        walk j from 0 to NC[b] {
          when md <= 1 or md >= 4 { when NN[16 * a + i] == NN[16 * b + j] and NT[16 * a + i] == NT[16 * b + j] { hit = 1 } }
          else { when NT[16 * a + i] == NT[16 * b + j] { hit = 1 } }
        }
        when hit == 0 { same = 0 }
      }
    }
  }
  lost = 0
  walk g from 0 to nm {
    hit = 0
    walk a from 0 to nn { walk i from 0 to NC[a] { when NT[16 * a + i] == MT[g] { hit = 1 } } }
    x = 0
    walk o from 0 to no { when OUT[2 * o + 1] == MT[g] { x = 1 } }
    when hit == 0 and x == 0 { lost += 1 }
  }
  twice = 0
  walk a from 0 to nn {
    walk i from 0 to NC[a] {
      walk j from i + 1 to NC[a] { when NT[16 * a + i] != 0 and NT[16 * a + i] < 50 and NT[16 * a + i] == NT[16 * a + j] { twice += 1 } }
    }
  }
  differ = 0
  walk a from 0 to nn {
    walk b from a + 1 to nn {
      walk i from 0 to NC[a] {
        x = 0
        y = 0
        walk j from 0 to NC[b] {
          when NN[16 * b + j] == NN[16 * a + i] { x = 1  when NT[16 * b + j] == NT[16 * a + i] { y = 1 } }
        }
        when x == 1 and y == 0 { differ += 1 }
      }
    }
  }
  ; back: a text a node changed or took out, held by it again
  back = 0
  walk o from 0 to no {
    walk i from 0 to NC[OUT[2 * o]] { when NT[16 * OUT[2 * o] + i] == OUT[2 * o + 1] and OUT[2 * o + 1] != 0 { back += 1 } }
  }
  two = 0
  walk a from 0 to nn {
    walk i from 0 to NC[a] {
      x = 0
      walk j from 0 to i { when NN[16 * a + j] == NN[16 * a + i] { x = 1 } }
      when x == 0 {
        y = 0
        walk j from i + 1 to NC[a] { when NN[16 * a + j] == NN[16 * a + i] and NT[16 * a + j] != NT[16 * a + i] { y = 1 } }
        two += y
      }
    }
  }
  when md == 0 { say "    given        " } else when md == 1 { say "    given, all   " } else when md == 2 { say "    place        " }
  else when md == 3 { say "    content      " } else when md == 4 { say "    stepped      " } else { say "    made from    " }
  say "same ", same, "  lost ", lost, "  twice ", twice, "  differ ", differ, "  unmet ", unmet, "  back ", back, "  two ", two
}
act keep {  ; what is held now, kept to be compared
  walk j from 0 to 64 { KN[j] = NN[j]  KT[j] = NT[j]  KS[j] = NS[j] }
  walk k from 0 to 4 { KC[k] = NC[k] }
}
act same_kept {  ; sk: every node holds now what it held when kept (the same entries, any order)
  shares nn sk
  local hit
  sk = 1
  walk a from 0 to nn {
    when KC[a] != NC[a] { sk = 0 }
    walk i from 0 to NC[a] {
      hit = 0
      walk j from 0 to KC[a] { when KN[16 * a + j] == NN[16 * a + i] and KT[16 * a + j] == NT[16 * a + i] { hit = 1 } }
      when hit == 0 { sk = 0 }
    }
  }
}
act round {  ; every node meets every other, again, until nothing changes (at most 6 rounds)
  shares ma mb nn sk
  walk r from 0 to 6 {
    do keep
    walk a from 0 to nn { walk b from a + 1 to nn { ma = a  mb = b  do meeting } }
    do same_kept
    close when sk == 1
  }
}
act begin_all {  ; nodes 0 .. nn - 1, all holding text 11 under name 1 (as each way names it)
  shares md nm nn pk pn pt
  walk a from 0 to nn { pk = a  pn = 1  pt = 11  do put }
  nm = 1
}
act ch {  ; node ek's text under name 1, now ec0, becomes ec
  shares ec ec0 ek en et et0
  en = 1  et0 = ec0  et = ec
  do change
}

make NN 64
make NT 64
make NS 64
make NC 4
make SN 64
make ST 64
make SS 64
make SC 4
make MT 32
make OUT 32
make KN 64
make KT 64
make KS 64
make KC 4
make FROM 128
make FROM2 128
make STK 256
walk sc from 0 to 22 {
  when sc == 0 { say "1. different texts, different names: A (a: t1), B (b: t2); A meets B\n" }
  when sc == 1 { say "2. the same text, the same name: A, B (a: t1); A meets B\n" }
  when sc == 2 { say "3. the same text, two names: A (a: t1), B (b: t1); A meets B\n" }
  when sc == 3 { say "4. two texts, one name: A (a: t1), B (a: t2); A meets B\n" }
  when sc == 4 { say "5. a text put twice in one node: A (a: t1, b: t1), B (); A meets B\n" }
  when sc == 5 { say "6. three in a ring: A (a: t1), B (b: t2), C (a: t3); A-B, B-C, C-A, A-B\n" }
  when sc == 6 { say "7. a change: A, B (a: t1); A's a becomes t4; they meet\n" }
  when sc == 7 { say "8. a change met by a change: A, B (a: t1); A's a becomes t4, B's t5; they meet\n" }
  when sc == 8 { say "9. a change and an old copy: A, B, C (a: t1); A's a becomes t4; A-B, B-C, C-A\n" }
  when sc == 9 { say "10. taken out: A, B (a: t1); A takes a out; they meet\n" }
  when sc == 10 { say "11. renamed: A, B (a: t1); A calls it b instead; they meet\n" }
  when sc == 11 { say "12. changes of different count: A, B (a: t1); A's a becomes t4 then t6, B's t5; they meet\n" }
  when sc == 12 { say "13. changed and changed back: A, B (a: t1); A's a becomes t4, then t1 again; they meet\n" }
  when sc == 13 { say "14. taken out and put again: A, B (a: t1); A takes a out, then puts a: t7; they meet\n" }
  when sc == 14 { say "15. taken out at one, changed at the other: A, B (a: t1); A takes a out, B's a becomes t5; they meet\n" }
  when sc == 15 { say "16. two changes, met in either order: A, B, C (a: t1); A's a becomes t4, C's t5; B meets A then C, or C then A; then all meet until nothing changes\n" }
  when sc == 16 { say "17. two changes, then one made from both: A, B (a: t1); A's a becomes t4, B's t5; they meet; A makes t6 from t4 and t5; they meet\n" }
  when sc == 17 { say "18. one made from both while the other changes again: as 17, but before they meet again B makes t7 from t5\n" }
  when sc == 18 { say "19. both make one from both, the same: as 17, and B also makes t6 from t4 and t5; they meet\n" }
  when sc == 19 { say "20. both make one from both, differently: as 17, but B makes t8 from t4 and t5; they meet\n" }
  when sc == 20 { say "21. taken out at one, changed at the other, then decided: as 15; they meet; A makes t6 from both (or takes both out); they meet\n" }
  when sc == 21 { say "22. a ring, decided at one, then an old copy: A, B, C (a: t1), D (a: t1) apart; A's a becomes t4, C's t5; all meet; B makes t6 from both; all meet; D meets A\n" }
  walk m0 from 0 to 6 {
    md = m0
    next when sc >= 16 and md != 5
    walk od from 0 to 2 {
      next when od == 1 and sc != 15
      NC[0] = 0  NC[1] = 0  NC[2] = 0  NC[3] = 0
      nm = 0  no = 0  unmet = 0  nn = 2
      walk j from 0 to 128 { FROM[j] = 0  FROM2[j] = 0 }
      when sc == 0 { pk = 0  pn = 1  pt = 11  do put  pk = 1  pn = 2  pt = 12  do put  ma = 0  mb = 1  do meeting }
      when sc == 1 { do begin_all  ma = 0  mb = 1  do meeting }
      when sc == 2 { pk = 0  pn = 1  pt = 11  do put  pk = 1  pn = 2  pt = 11  do put  ma = 0  mb = 1  do meeting }
      when sc == 3 { pk = 0  pn = 1  pt = 11  do put  pk = 1  pn = 1  pt = 12  do put  ma = 0  mb = 1  do meeting }
      when sc == 4 { pk = 0  pn = 1  pt = 11  do put  pk = 0  pn = 2  pt = 11  do put  ma = 0  mb = 1  do meeting }
      when sc == 5 {
        nn = 3
        pk = 0  pn = 1  pt = 11  do put  pk = 1  pn = 2  pt = 12  do put  pk = 2  pn = 1  pt = 13  do put
        ma = 0  mb = 1  do meeting  ma = 1  mb = 2  do meeting  ma = 2  mb = 0  do meeting  ma = 0  mb = 1  do meeting
      }
      when sc == 6 { do begin_all  ek = 0  ec0 = 11  ec = 14  do ch  ma = 0  mb = 1  do meeting }
      when sc == 7 { do begin_all  ek = 0  ec0 = 11  ec = 14  do ch  ek = 1  ec = 15  do ch  ma = 0  mb = 1  do meeting }
      when sc == 8 {
        nn = 3  do begin_all
        ek = 0  ec0 = 11  ec = 14  do ch
        ma = 0  mb = 1  do meeting  ma = 1  mb = 2  do meeting  ma = 2  mb = 0  do meeting
      }
      when sc == 9 { do begin_all  ek = 0  ec0 = 11  ec = 0  do ch  ma = 0  mb = 1  do meeting }
      when sc == 10 {
        do begin_all
        ; called b instead: a taken out, the text put under b
        ek = 0  ec0 = 11  ec = 0  do ch
        pk = 0  pn = 2  pt = 11  do put
        ma = 0  mb = 1  do meeting
      }
      when sc == 11 {
        do begin_all
        ek = 0  ec0 = 11  ec = 14  do ch  ec0 = 14  ec = 16  do ch
        ek = 1  ec0 = 11  ec = 15  do ch
        ma = 0  mb = 1  do meeting
      }
      when sc == 12 { do begin_all  ek = 0  ec0 = 11  ec = 14  do ch  ec0 = 14  ec = 11  do ch  ma = 0  mb = 1  do meeting }
      when sc == 13 {
        do begin_all
        ek = 0  ec0 = 11  ec = 0  do ch
        when md >= 4 { ek = 0  ec0 = 0  ec = 17  do ch } else { pk = 0  pn = 1  pt = 17  do put }
        ma = 0  mb = 1  do meeting
      }
      when sc == 14 {
        do begin_all
        ek = 0  ec0 = 11  ec = 0  do ch
        ek = 1  ec0 = 11  ec = 15  do ch
        ma = 0  mb = 1  do meeting
      }
      when sc == 15 {
        nn = 3  do begin_all
        ek = 0  ec0 = 11  ec = 14  do ch
        ek = 2  ec0 = 11  ec = 15  do ch
        when od == 0 { ma = 1  mb = 0  do meeting  mb = 2  do meeting } else { ma = 1  mb = 2  do meeting  mb = 0  do meeting }
        do round
      }
      when sc >= 16 and sc <= 19 {
        do begin_all
        ek = 0  ec0 = 11  ec = 14  do ch  ek = 1  ec = 15  do ch
        ma = 0  mb = 1  do meeting
        ek = 0  ea = 14  eb = 15  et = 16  do from_two
        when sc == 17 { ek = 1  ec0 = 15  ec = 17  do ch }
        when sc == 18 { ek = 1  ea = 14  eb = 15  et = 16  do from_two }
        when sc == 19 { ek = 1  ea = 14  eb = 15  et = 18  do from_two }
        ma = 0  mb = 1  do meeting
      }
      when sc == 20 {
        do begin_all
        ek = 0  ec0 = 11  ec = 0  do ch
        ek = 1  ec0 = 11  ec = 15  do ch
        ma = 0  mb = 1  do meeting
        ; A decides: the nothing it made, and B's t5, into t6
        x1 = 0
        walk i from 0 to NC[0] { when NT[i] >= 50 { x1 = NT[i] } }
        ek = 0  ea = x1  eb = 15  et = 16  do from_two
        ma = 0  mb = 1  do meeting
      }
      when sc == 21 {
        nn = 4  do begin_all
        ek = 0  ec0 = 11  ec = 14  do ch  ek = 2  ec = 15  do ch
        ; D stays apart while A, B, C meet
        nn = 3  do round
        ek = 1  ea = 14  eb = 15  et = 16  do from_two
        do round
        nn = 4  ma = 3  mb = 0  do meeting
      }
      when od == 0 and sc == 15 { do keep }
      when sc != 15 or od == 1 { do look }
      when sc == 15 and od == 1 { do same_kept  say "  order ", sk }
      when sc != 15 or od == 1 { say "\n" }
    }
  }
}
