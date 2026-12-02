; send8: a message read with reading 8 (reading 7, each held view its own place in the blend, below the message's own), against several sources with their texts
;   send8 MESSAGE OUT.bm A.cnt A.txt B.cnt B.txt ...      (growing; against nothing: an empty source's counts and text)
use "coder.b"
nord = 6
fclose = 12
fshort = 3
ftwo = 1
reading = 8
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
say n, " symbols -> ", bits, " bits (reading 8)\n"
