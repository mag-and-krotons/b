; bcc: the B language, compiled to the B assembly, in B (bcc.py, written in B).
;   bcc PROGRAM.b PROGRAM.s          then: bas PROGRAM.s PROGRAM
; bcc.py built it first; since then it builds itself, and its code holds an act's positions in registers too.
use "cc/front.b"
use "cc/parse.b"
use "cc/gen.b"
use "cc/stmt.b"
use "cc/acts.b"

whole ARGP u8

make SYMB 1 << 24
make SYO 1 << 20
make SYL 1 << 20
make SYT 262144
make IB 65536
make SRC 1 << 26
make KEEP 1 << 26
make SEENB 1 << 16
make UPATH 1
make UDIR 1
make PN 1
nsym = 0
nsymb = 0
nsrc = 0
nkeep = 0
nseen = 0
do keywords

; the program, every use in place
name ARGP from arg 1
make UPATH #ARGP + 1
walk q from 0 to #ARGP { UPATH[q] = ARGP[q] }
UPATH[#ARGP] = 0
k = 0
walk q from 0 to #ARGP { when ARGP[q] == 47 { k = q } }
make UDIR k
walk q from 0 to k { UDIR[q] = ARGP[q] }
do expand
make FIN nsrc
walk q from 0 to nsrc { FIN[q] = SRC[q] }
swap SRC FIN
do lex

; its nodes
make NK 4 * nt + 65536
make N1 4 * nt + 65536
make N2 4 * nt + 65536
make N3 4 * nt + 65536
make N4 4 * nt + 65536
make N5 4 * nt + 65536
make NLN 4 * nt + 65536
make LP 4 * nt + 65536
make LSTK 4 * nt + 65536
make WW 1 << 20
make ACTSYM 65536
make ACTBODY 65536
make ACTLS 65536
make ACTLN 65536
make ACTOF 1 << 20
make ALP 1 << 20
make LOCMARK 1 << 20
make SHMARK 1 << 20
make OWNR 1 << 20
make OWNRL 1 << 20
make OWNW 1 << 20
nn = 1
nlp = 0
lsp = 0
nacts = 0
nalp = 0
curact = 0
tp = 0
do p_program
prog = rn

; its assembly
ONE = 1 << 40
make OUTB 1 << 26
make DTB 1 << 24
make DIG 32
make ALLSL 1 << 20
make FSLOT 1 << 20
make FRP 1 << 20
make FRS 65536
make FRN 65536
make WLIM 4 * nt + 65536
make WUS 4 * nt + 65536
make WUN 4 * nt + 65536
make WWS 4 * nt + 65536
make WWN 4 * nt + 65536
make UPS 1 << 20
make UPW 1 << 20
make WRS 1 << 20
make KUS 1 << 22
make KUW 1 << 22
make KWR 1 << 22
make ENS 1 << 22
make ENR 1 << 22
make ORDA 1 << 20
make LOOPN 4096
make LOOPO 4096
make TAILL 1 << 18
make TAILT 1 << 18
make TAILN 1 << 18
make TAILS 1 << 18
make MSGB 1 << 20
make SAVR 16
make SAVR2 16
make TMPB 1 << 24
make AUS 65536
make AUN 65536
make AWS 65536
make AWN 65536
regmask = 0
busy = 0
sysused = 0
mv_droplocal = 0
make FREE0 16
make VREG 11
VREG[0] = 3  VREG[1] = 12  VREG[2] = 13  VREG[3] = 14  VREG[4] = 15
VREG[5] = 8  VREG[6] = 9  VREG[7] = 10  VREG[8] = 6  VREG[9] = 7  VREG[10] = 5
nvreg = 10
nout = 0
ndt = 0
ntexts = 0
lcount = 0
nloops = 0
ntails = 0
nens = 0
nfr = 0
nkus = 0
nkwr = 0
nlimits = 0
used_fail = 0
used_hex = 0
used_num = 0
used_put = 0
do gen
give OUTB nout to arg 2
