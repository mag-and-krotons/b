; walkb: the same walk by band.b, for the structure's assembly's to be checked against
use "../band.b"
whole TX u8
take TX from arg 1
make W #TX + 1
walk d from 0 to #TX { W[d] = TX[d] }
bk = #TX
do bwalk
act sv {
  shares v
  when v >= 0x8000000000000000 { say "-", 0 - v } else { say v }
}
say "the walk's remainder: "
v = w0  do sv  say " "  v = w1  do sv  say " "  v = w2  do sv  say " "  v = w3  do sv  say "\n"
