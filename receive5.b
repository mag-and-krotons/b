; receive5: a message read back with reading 5; one read with reading 1 is refused
;   receive5 IN.bm OUT A.cnt A.txt ...
use "coder.b"
nord = 6
fclose = 12
fshort = 3
ftwo = 1
reading = 5
sfirst = 3
nsrc = (args - 3) / 2
stexts = 1
take bm from arg 1
growing = 1
do open_sources
do check
do decode
give ms n to arg 2
say n, " symbols received (reading 5)\n"
