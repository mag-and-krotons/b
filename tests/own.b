; own: a whole taken from a file holds its own bytes: the file written over after, the whole is as it was, and it can
; be written back to that same file.   own FILE
whole A u8
whole B u8
whole P u8
name P from arg 1
make B #P + 1
walk j from 0 to #P { B[j] = P[j] }
B[#P] = 0
swap P B
text B "first"
give B #B to path P
take A from path P
text B "x"
give B #B to path P
say "the whole, the file written over: ", raw A #A, "\n"
give A #A to path P
take B from path P
say "written back to the same file: ", raw B #B, "\n"
drop path P
