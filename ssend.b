; ssend: a message read against a state of several sources, following their texts (SPEC 4, 4.1, 4.2, 5), in B.
;   ssend MESSAGE OUT.bm A.cnt A.txt B.cnt B.txt ...     (as `b store send STORE MESSAGE OUT.bm`: growing)
use "coder.b"

sfirst = 3
nsrc = (args - 3) / 2
stexts = 1
take ms from arg 1
n = #ms
growing = 1
do open_sources
do start_reading
do encode
give out op to arg 2
say n, " symbols -> ", bits, " bits against state ", hex state 16, " (", nsrc, " sources)\n"
