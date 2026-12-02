; account: where a message's bits go under reading 3. For every symbol it read, a record of 11 u32: the symbol's
; frequency and the sum (its cost is log2(sum / frequency) bits), and the places it stood in when it read it: the long
; place (its length, where, 1 if in the message itself), the second place (its length, where), and whether the second
; place leaned (it does not while the long place follows a held text); then the frequency and sum before either lean.
;   account MESSAGE TRACE A.cnt A.txt ...
use "../coder.b"
whole TRC u32
nord = 6
fclose = 12
fshort = 3
ftwo = 1
reading = 3
sfirst = 3
nsrc = (args - 3) / 2
stexts = 1
take ms from arg 1
n = #ms
growing = 1
do open_sources
do start_reading
make TRC 11 * n + 11
walk t from 0 to n {
  do freq3
  x = ms[t]
  TRC[11 * t + 9] = fb
  when TE[x] == 1 { TRC[11 * t + 9] = FV[x] }
  TRC[11 * t + 10] = FS
  do lean
  do lean2
  x = ms[t]
  fx = fb
  when TE[x] == 1 { fx = FV[x] }
  TRC[11 * t] = fx
  TRC[11 * t + 1] = FS
  when fL > 0 and fp < flen { TRC[11 * t + 2] = fL  TRC[11 * t + 3] = fp  TRC[11 * t + 4] = fself }
  when f2L > 0 and f2p < t { TRC[11 * t + 5] = f2L  TRC[11 * t + 6] = f2p }
  TRC[11 * t + 7] = f2judged
  do add
  do step_follow
  do step_follow2
}
give TRC 44 * n to arg 2
say n, " symbols accounted\n"
