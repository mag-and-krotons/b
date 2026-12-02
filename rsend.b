; rsend: a message read with reading 2 settings given: FSHORT (follow the last FSHORT symbols when no longer place is found; 0: not), FTWO (a second place: 1, or not: 0)
;   rsend FSHORT FTWO (0 or 1) MESSAGE OUT.bm A.cnt A.txt B.cnt B.txt ...      (growing)
use "coder.b"
use "bench/common.b"
nord = 6
fclose = 12
an = 1  do argnum  fshort = av
an = 2  do argnum  ftwo = av
reading = 2
sfirst = 5
nsrc = (args - 5) / 2
stexts = 1
take ms from arg 3
n = #ms
growing = 1
do open_sources
do start_reading
do encode
give out op to arg 4
say n, " symbols -> ", bits, " bits (reading 2: short ", fshort, ", second place ", ftwo, ")\n"
