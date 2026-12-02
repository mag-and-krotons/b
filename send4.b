; send4: a message read with reading 4 (reading 3, with what the message has grown fading), against several sources with their texts
;   send4 MESSAGE OUT.bm A.cnt A.txt B.cnt B.txt ...      (growing; against nothing: an empty source's counts and text)
use "coder.b"
nord = 6
fclose = 12
fshort = 3
ftwo = 1
reading = 4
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
say n, " symbols -> ", bits, " bits (reading 4)\n"
