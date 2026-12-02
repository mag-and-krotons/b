; t_front: the program at arg 1, every use in place, to arg 2; then its token count
use "front.b"
whole ARGP u8
whole SRC2 u8
make SYMB 1 << 24
make SYO 1 << 20
make SYL 1 << 20
make SYT 262144
make IB 65536
make SRC 1 << 26
make KEEP 1 << 26
make SEENB 1 << 16
nsym = 0
nsymb = 0
nsrc = 0
nkeep = 0
nseen = 0
do keywords
name ARGP from arg 1
make UPATH #ARGP + 1
walk q from 0 to #ARGP { UPATH[q] = ARGP[q] }
UPATH[#ARGP] = 0
k = 0
walk q from 0 to #ARGP { when ARGP[q] == 47 { k = q } }
make UDIR k
walk q from 0 to k { UDIR[q] = ARGP[q] }
do expand
give SRC nsrc to arg 2
make SRC2 nsrc
walk q from 0 to nsrc { SRC2[q] = SRC[q] }
swap SRC SRC2
do lex
say nt, " tokens, ", nsym, " names\n"
