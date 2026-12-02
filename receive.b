; receive: a message read back against the same state (SPEC section 5), in B.
;   receive STATE.cnt IN.bm OUT [still]
; It refuses a message read against another state.
use "coder.b"

sfirst = 1
nsrc = 1
stexts = 0
take bm from arg 2
growing = 1
when args > 4 { growing = 0 }
do open_sources
do check
do decode
give ms n to arg 3
say n, " symbols received; read against state ", hex state 16, "\n"
