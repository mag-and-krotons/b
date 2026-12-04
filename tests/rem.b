; rem: every text a store holds, read against all the others: its remainder, and the text made again from it alone,
; whole and giving its name; and a text read against all held (as a meeting reads what one lacks).
;   rem STORE [TEXT]
use "../hold.b"
use "../rem.b"
whole ARG u8
whole KEEP u8
name ARG from arg 1
make HDIR0 #ARG + 1
walk j from 0 to #ARG { HDIR0[j] = ARG[j] }
HDIR0[#ARG] = 0
do hold_load
; each held text against all the others: its remainder, and the text again from it
tot = 0
totr = 0
ok = 0
walk i from 0 to nheld {
  make RB #HT - HL[i]
  q = 0
  walk k from 0 to nheld { when k != i { walk j from 0 to HL[k] { RB[q + j] = HT[HO[k] + j] }  q += HL[k] } }
  do rem_base
  make KNT HL[i]
  walk j from 0 to HL[i] { KNT[j] = HT[HO[i] + j] }
  make KEEP #KNT
  walk j from 0 to #KNT { KEEP[j] = KNT[j] }
  do rem_make
  do rem_read
  same = 0
  when rok == 1 and #KNT == #KEEP {
    same = 1
    walk j from 0 to #KNT { when KNT[j] != KEEP[j] { same = 0  close } }
  }
  do text_name
  when same == 1 and hname == HN[i] { ok += 1 }
  tot += #KEEP
  totr += rm
}
say nheld, " texts, each against the others: ", ok, " came back whole from their remainders; ", tot, " symbols as ", totr, " bytes of remainder\n"
; one more: a held text with a line in 40 changed, against all held
when args > 2 {
  take KNT from arg 2
  make KEEP #KNT
  walk j from 0 to #KNT { KEEP[j] = KNT[j] }
  make RB #HT
  walk j from 0 to #HT { RB[j] = HT[j] }
  do rem_base
  do rem_make
  do rem_read
  same = 0
  when rok == 1 and #KNT == #KEEP { same = 1  walk j from 0 to #KNT { when KNT[j] != KEEP[j] { same = 0  close } } }
  say "an edited text, ", #KEEP, " symbols: ", rm, " bytes of remainder; came back whole: ", same, "\n"
}
