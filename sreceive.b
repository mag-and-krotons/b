; sreceive: a message read back against a state of several sources, following their texts, in B.
;   sreceive IN.bm OUT A.cnt A.txt B.cnt B.txt ...       (as `b store receive STORE IN.bm OUT`)
use "coder.b"

sfirst = 3
nsrc = (args - 3) / 2
stexts = 1
take bm from arg 1
growing = 1
do open_sources
do check
do decode
give ms n to arg 2
say n, " symbols received\n"
