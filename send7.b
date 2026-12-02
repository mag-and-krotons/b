; send7: a message read with reading 7 (reading 6's blend, read as 8 binary decisions a symbol), against several sources with their texts
;   send7 MESSAGE OUT.bm A.cnt A.txt B.cnt B.txt ...      (growing; against nothing: an empty source's counts and text)
use "coder.b"
nord = 6
fclose = 12
fshort = 3
ftwo = 1
reading = 7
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
say n, " symbols -> ", bits, " bits (reading 7)\n"
