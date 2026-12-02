; send: a message read against a state, carrying only the remainder (SPEC sections 4, 4.1, 4.2, 5), in B.
;   send STATE.cnt MESSAGE OUT.bm [still]      (any fourth argument: the state does not grow as the message passes)
use "coder.b"

sfirst = 1
nsrc = 1
stexts = 0
take ms from arg 2
n = #ms
growing = 1
when args > 4 { growing = 0 }
do open_sources
do start_reading
do encode
give out op to arg 3
say n, " symbols -> ", bits, " bits; read against state ", hex state 16, "\n"
