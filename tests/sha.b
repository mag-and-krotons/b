; sha: SHA-512 of a file (arg 1), in hex
use "../sha512.b"
take HM from arg 1
hn = #HM
make BY 1024
do sha512_start
bo = 0
do sha512
walk i from 0 to 64 { say hex BY[i] 2 }
say "\n"
