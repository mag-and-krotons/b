; rreceive: a message read back with reading 2 settings given (as rsend)
;   rreceive FSHORT FTWO (0 or 1) IN.bm OUT A.cnt A.txt ...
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
take bm from arg 3
growing = 1
do open_sources
do check
do decode
give ms n to arg 4
say n, " symbols received\n"
