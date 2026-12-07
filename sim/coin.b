; coin: what to do when one coin is paid twice from the same step, simulated before any rule is fixed. Three nodes;
; 6 coins, each first held by node 0. A payment is a step: (coin, made from which step, paid to whom, its maker, its
; count). Nodes hold the steps they have heard; a coin's holder, at a node, is found by walking its steps from the first.
; Where two steps are made from one (a double spend), the rule says what stands:
;   0 keep both     both payees hold it
;   1 refuse both   it stays with the one who paid twice
;   2 first heard   the step this node heard first stands
;   3 fixed order   the step whose own name (maker, count) comes first stands
; Looked at: coins held in all (6 if nothing is made from nothing), whether every node agrees, and whether the order of
; meetings changes the outcome.
whole SC u64        ; steps: coin, made from (step index + 1; 0: the first), payee, maker, count
whole SF u64
whole SP u64
whole SM u64
whole SN u64
whole KN u8         ; per node, per step: heard (and when: 1 + the order heard)
whole KO u64
whole HOLD u64      ; per node, per coin: who holds it (99: none)
whole HA u64        ; the holdings at the end of the first order
act add_step {  ; step ns: coin c0, made from f0, paid to p0, made by m0, its count k0
  shares c0 f0 k0 m0 ns p0
  SC[ns] = c0  SF[ns] = f0  SP[ns] = p0  SM[ns] = m0  SN[ns] = k0
  ns += 1
}
act takes_in {  ; node hn hears step hs (if not yet), in order
  shares hn hs tick
  when KN[16 * hn + hs] == 0 { KN[16 * hn + hs] = 1  tick += 1  KO[16 * hn + hs] = tick }
}
act join {  ; nodes ma and mb hear every step the other has heard
  shares hn hs ma mb ns
  walk s from 0 to ns {
    when KN[16 * ma + s] == 1 { hn = mb  hs = s  do takes_in }
    when KN[16 * mb + s] == 1 { hn = ma  hs = s  do takes_in }
  }
}
act holders {  ; HOLD for node hn, by rule ru (rule 0 counts a coin for every payee at a split: extra holdings in ext)
  shares ext hn ns ru
  local cur best nk
  walk c from 0 to 6 {
    cur = 0
    holder = 0
    walk {
      ; the steps this node heard, made from cur, for coin c
      nk = 0
      best = 99
      walk s from 0 to ns {
        when SC[s] == c and SF[s] == cur and KN[16 * hn + s] == 1 {
          nk += 1
          when best == 99 { best = s } else {
            when ru == 2 and KO[16 * hn + s] < KO[16 * hn + best] { best = s }
            when ru == 3 and (SM[s] < SM[best] or (SM[s] == SM[best] and SN[s] < SN[best])) { best = s }
          }
        }
      }
      close when nk == 0
      when nk > 1 and ru == 0 { ext += nk - 1 }
      close when nk > 1 and ru == 1
      holder = SP[best]
      cur = best + 1
    }
    HOLD[8 * hn + c] = holder
  }
}
make SC 16  make SF 16  make SP 16  make SM 16  make SN 16
make KN 48  make KO 48  make HOLD 24  make HA 24
walk ru from 0 to 4 {
  walk od from 0 to 2 {
    ns = 0  tick = 0
    walk j from 0 to 48 { KN[j] = 0  KO[j] = 0 }
    ; node 0 pays coins 0 and 1 to node 1, coin 2 to node 2; all meet
    c0 = 0  f0 = 0  p0 = 1  m0 = 0  k0 = 1  do add_step
    c0 = 1  f0 = 0  p0 = 1  m0 = 0  k0 = 2  do add_step
    c0 = 2  f0 = 0  p0 = 2  m0 = 0  k0 = 3  do add_step
    walk s from 0 to ns { hn = 0  hs = s  do takes_in }
    ma = 0  mb = 1  do join  ma = 1  mb = 2  do join  ma = 0  mb = 2  do join
    ; cut off from each other, node 1 pays coin 0 to node 0, and the same coin, from the same step, to node 2
    c0 = 0  f0 = 1  p0 = 0  m0 = 1  k0 = 1  do add_step
    hn = 1  hs = ns - 1  do takes_in
    c0 = 0  f0 = 1  p0 = 2  m0 = 1  k0 = 2  do add_step
    hn = 1  hs = ns - 1  do takes_in
    ; node 1 reaches each payee alone, in the order given: node 0 hears the first payment, node 2 the second
    KN[16 * 0 + 3] = 1  tick += 1  KO[16 * 0 + 3] = tick
    KN[16 * 2 + 4] = 1  tick += 1  KO[16 * 2 + 4] = tick
    ; node 2 pays coin 2 on to node 0 (an honest payment)
    c0 = 2  f0 = 3  p0 = 0  m0 = 2  k0 = 1  do add_step
    hn = 2  hs = ns - 1  do takes_in
    ; then all meet, in one order or the other
    when od == 0 { ma = 0  mb = 2  do join  ma = 2  mb = 1  do join  ma = 0  mb = 1  do join }
    else { ma = 2  mb = 1  do join  ma = 0  mb = 1  do join  ma = 0  mb = 2  do join }
    ext = 0
    walk hn0 from 0 to 3 { hn = hn0  do holders }
    agree = 1
    walk c from 0 to 6 { when HOLD[c] != HOLD[8 + c] or HOLD[c] != HOLD[16 + c] { agree = 0 } }
    when od == 0 { walk j from 0 to 24 { HA[j] = HOLD[j] } }
    when od == 1 {
      same = 1
      walk j from 0 to 24 { when HA[j] != HOLD[j] { same = 0 } }
      when ru == 0 { say "keep both     " } else when ru == 1 { say "refuse both   " } else when ru == 2 { say "first heard   " } else { say "fixed order   " }
      say "coins held ", 6 + ext / 3, " of 6   nodes agree ", agree, "   order changes nothing ", same
      say "   coin 0 held by"
      walk hn0 from 0 to 3 { say " ", HOLD[8 * hn0] }
      say "   coin 2 held by"
      walk hn0 from 0 to 3 { say " ", HOLD[8 * hn0 + 2] }
      say "\n"
    }
  }
}
