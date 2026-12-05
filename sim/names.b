; names: what a name does, simulated before anything is fixed. Nodes hold texts under names; nodes meet; what each
; holds afterwards is looked at. A text is a number (the same number: the same symbols); a name is a number.
; The ways of naming tried:
;   0 given        the name the text came with; under a name both hold, texts that differ stay as they are
;   1 given, all   the name the text came with; under a name, every text either holds is kept
;   2 place        a text is called by where it stands in what the node holds (the order it came in)
;   3 content      a text is called by its symbols (the name made from the text)
;   4 given, stepped  the name the text came with, and how many steps its text has been changed (each change one
;                  step on); under a name, the one stepped further stands; stepped as far and different: both kept
; What is looked at, after the meetings:
;   same       the nodes hold the same
;   lost       texts no node holds any more
;   twice      a text held twice by one node
;   differ     names both nodes hold that call different texts at each
;   unmet      names under which the nodes held different texts and gave nothing
;   kept       given names still calling their texts somewhere (of how many given)
;   back       a text taken out by its node and given back to it by another

whole NN u64        ; per node (16 room each): the names, the texts, how many
whole NT u64
whole NC u64
whole NS u64        ; per text: how many steps it has been changed
whole SN u64        ; the same, as they were when the meeting began
whole ST u64
whole SC u64
whole SS u64
whole GN u64        ; every name given, and its text, as given
whole GT u64
whole OUT u64       ; texts taken out by their node: which node, which text

act add {  ; node ak holds text at under name an, stepped as
  shares ak an as at
  NN[16 * ak + NC[ak]] = an
  NT[16 * ak + NC[ak]] = at
  NS[16 * ak + NC[ak]] = as
  NC[ak] += 1
}
act offer {  ; what node gf holds that node gt lacks, given to it, as the way of naming md says
  shares ak an as at gf gt md unmet
  walk i from 0 to SC[gf] {
    n = SN[16 * gf + i]
    t = ST[16 * gf + i]
    sv = SS[16 * gf + i]
    as = sv
    when md == 4 {
      ; under the same name: the one stepped further stands; as far and different, both
      later = 0
      same = 0
      walk j from 0 to SC[gt] {
        when SN[16 * gt + j] == n {
          when SS[16 * gt + j] > sv { later = 1 }
          when SS[16 * gt + j] == sv and ST[16 * gt + j] == t { same = 1 }
        }
      }
      when later == 0 and same == 0 {
        walk j from 0 to NC[gt] {
          when NN[16 * gt + j] == n and NS[16 * gt + j] < sv { NS[16 * gt + j] = 99 }
        }
        ; those stepped behind are taken out
        k = 0
        walk j from 0 to NC[gt] {
          when NS[16 * gt + j] != 99 {
            NN[16 * gt + k] = NN[16 * gt + j]  NT[16 * gt + k] = NT[16 * gt + j]  NS[16 * gt + k] = NS[16 * gt + j]
            k += 1
          }
        }
        NC[gt] = k
        ak = gt  an = n  at = t  do add
      }
      next
    }
    has = 0
    named = 0
    walk j from 0 to SC[gt] {
      m = SN[16 * gt + j]
      u = ST[16 * gt + j]
      when md == 0 or md == 1 {
        when m == n { named = 1  when u == t { has = 1 } }
      } else {
        when u == t { has = 1 }
      }
    }
    when has == 0 {
      when md == 0 {
        when named == 1 { unmet += 1 } else { ak = gt  an = n  at = t  do add }
      } else when md == 1 { ak = gt  an = n  at = t  do add }
      else when md == 2 { ak = gt  an = NC[gt]  at = t  do add }
      else { ak = gt  an = t  at = t  do add }
    }
  }
}
act meeting {  ; nodes ma and mb meet
  shares gf gt ma mb
  walk j from 0 to 48 { SN[j] = NN[j]  ST[j] = NT[j]  SS[j] = NS[j] }
  walk k from 0 to 3 { SC[k] = NC[k] }
  gf = ma  gt = mb  do offer
  gf = mb  gt = ma  do offer
}
act put {  ; node pk is given text pt under name pn: as each way names it
  shares ak an as at md ng pk pn pt
  ak = pk  at = pt  as = 0
  when md == 0 or md == 1 or md == 4 { an = pn } else when md == 2 { an = NC[pk] } else { an = pt }
  do add
  GN[ng] = pn
  GT[ng] = pt
  ng += 1
}
act edit {  ; node ek's text under given name en becomes et (for place: the same place; for content: a new name)
  shares ek en et md no
  local q
  walk i from 0 to NC[ek] {
    q = 16 * ek + i
    when ((md <= 1 or md == 4) and NN[q] == en) or (md == 2 and i == en) or (md == 3 and NT[q] == en) {
      OUT[2 * no] = ek
      OUT[2 * no + 1] = NT[q]
      no += 1
      NT[q] = et
      NS[q] += 1
      when md == 3 { NN[q] = et }
    }
  }
}
act look {  ; what the nodes hold now, said
  shares md nn ng no unmet
  local same lost twice differ kept back hit x y
  ; the same: every node holds every (name, text) the others hold (for place and content: every text)
  same = 1
  walk a from 0 to nn {
    walk b from 0 to nn {
      walk i from 0 to NC[a] {
        hit = 0
        walk j from 0 to NC[b] {
          when md <= 1 or md == 4 { when NN[16 * a + i] == NN[16 * b + j] and NT[16 * a + i] == NT[16 * b + j] { hit = 1 } }
          else { when NT[16 * a + i] == NT[16 * b + j] { hit = 1 } }
        }
        when hit == 0 { same = 0 }
      }
    }
  }
  ; lost: a text given (and not edited away by its own node) that no node holds
  lost = 0
  walk g from 0 to ng {
    hit = 0
    walk a from 0 to nn { walk i from 0 to NC[a] { when NT[16 * a + i] == GT[g] { hit = 1 } } }
    x = 0
    walk o from 0 to no { when OUT[2 * o + 1] == GT[g] { x = 1 } }
    when hit == 0 and x == 0 { lost += 1 }
  }
  twice = 0
  walk a from 0 to nn {
    walk i from 0 to NC[a] { walk j from i + 1 to NC[a] { when NT[16 * a + i] == NT[16 * a + j] { twice += 1 } } }
  }
  ; differ: a name both of two nodes hold, calling a text at one that it does not call at the other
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
  ; kept: a given name still calling its text somewhere
  kept = 0
  walk g from 0 to ng {
    hit = 0
    walk a from 0 to nn { walk i from 0 to NC[a] { when NN[16 * a + i] == GN[g] and NT[16 * a + i] == GT[g] { hit = 1 } } }
    kept += hit
  }
  ; back: a text a node took out, held by that node again
  back = 0
  walk o from 0 to no {
    walk i from 0 to NC[OUT[2 * o]] { when NT[16 * OUT[2 * o] + i] == OUT[2 * o + 1] { back += 1 } }
  }
  when md == 0 { say "    given            " } else when md == 1 { say "    given, all       " } else when md == 2 { say "    place            " }
  else when md == 3 { say "    content          " } else { say "    given, stepped   " }
  say "same ", same, "  lost ", lost, "  twice ", twice, "  differ ", differ, "  unmet ", unmet, "  kept ", kept, "/", ng, "  back ", back, "\n"
}

make NN 48
make NT 48
make NC 3
make NS 48
make SS 48
make SN 48
make ST 48
make SC 3
make GN 32
make GT 32
make OUT 32
walk sc from 0 to 9 {
  when sc == 0 { say "1. different texts, different names: A (a: t1), B (b: t2); A meets B\n" }
  when sc == 1 { say "2. the same text, the same name: A (a: t1), B (a: t1); A meets B\n" }
  when sc == 2 { say "3. the same text, two names: A (a: t1), B (b: t1); A meets B\n" }
  when sc == 3 { say "4. two texts, one name: A (a: t1), B (a: t2); A meets B\n" }
  when sc == 4 { say "5. a text put twice in one node: A (a: t1, b: t1), B (); A meets B\n" }
  when sc == 5 { say "6. three in a ring: A (a: t1), B (b: t2), C (a: t3); A-B, B-C, C-A, A-B\n" }
  when sc == 6 { say "7. an edit: A (a: t1) meets B; then A's a becomes t4; A meets B again\n" }
  when sc == 8 { say "9. an edit and an old copy: A, B, C all (a: t1); A's a becomes t4; A meets B; B meets C; C meets A\n" }
  when sc == 7 { say "8. an edit met by an edit: A, B both (a: t1); A's a becomes t4, B's becomes t5; they meet\n" }
  walk m0 from 0 to 5 {
    md = m0
    NC[0] = 0  NC[1] = 0  NC[2] = 0
    ng = 0  no = 0  unmet = 0  nn = 2
    when sc == 0 { pk = 0  pn = 1  pt = 11  do put  pk = 1  pn = 2  pt = 12  do put  ma = 0  mb = 1  do meeting }
    when sc == 1 { pk = 0  pn = 1  pt = 11  do put  pk = 1  pn = 1  pt = 11  do put  ma = 0  mb = 1  do meeting }
    when sc == 2 { pk = 0  pn = 1  pt = 11  do put  pk = 1  pn = 2  pt = 11  do put  ma = 0  mb = 1  do meeting }
    when sc == 3 { pk = 0  pn = 1  pt = 11  do put  pk = 1  pn = 1  pt = 12  do put  ma = 0  mb = 1  do meeting }
    when sc == 4 { pk = 0  pn = 1  pt = 11  do put  pk = 0  pn = 2  pt = 11  do put  ma = 0  mb = 1  do meeting }
    when sc == 5 {
      nn = 3
      pk = 0  pn = 1  pt = 11  do put  pk = 1  pn = 2  pt = 12  do put  pk = 2  pn = 1  pt = 13  do put
      ma = 0  mb = 1  do meeting  ma = 1  mb = 2  do meeting  ma = 2  mb = 0  do meeting  ma = 0  mb = 1  do meeting
    }
    when sc == 6 {
      pk = 0  pn = 1  pt = 11  do put  ma = 0  mb = 1  do meeting
      ek = 0  et = 14
      when md <= 1 or md == 4 { en = 1 } else when md == 2 { en = 0 } else { en = 11 }
      do edit
      ma = 0  mb = 1  do meeting
    }
    when sc == 7 {
      pk = 0  pn = 1  pt = 11  do put  ma = 0  mb = 1  do meeting
      when md <= 1 or md == 4 { en = 1 } else when md == 2 { en = 0 } else { en = 11 }
      ek = 0  et = 14  do edit
      when md <= 1 or md == 4 { en = 1 } else when md == 2 { en = 0 } else { en = 11 }
      ek = 1  et = 15  do edit
      ma = 0  mb = 1  do meeting
    }
    when sc == 8 {
      nn = 3
      pk = 0  pn = 1  pt = 11  do put  ma = 0  mb = 1  do meeting  mb = 2  do meeting
      when md <= 1 or md == 4 { en = 1 } else when md == 2 { en = 0 } else { en = 11 }
      ek = 0  et = 14  do edit
      ma = 0  mb = 1  do meeting  ma = 1  mb = 2  do meeting  ma = 2  mb = 0  do meeting
    }
    do look
  }
}
