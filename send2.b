; send2: a message read with reading 2 (the longest place first, then the last 3 symbols; a second place), against several sources with their texts
;   send2 MESSAGE OUT.bm A.cnt A.txt B.cnt B.txt ...      (growing; against nothing: an empty source's counts and text)
use "coder.b"
nord = 6
fclose = 12
fshort = 3
ftwo = 1
reading = 2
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
say n, " symbols -> ", bits, " bits (reading 2)\n"
