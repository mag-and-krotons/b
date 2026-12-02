; names: an act's names are its own unless it shares them
act count_up {                  ; its own j: the walk that does it is not disturbed
  shares total
  walk j from 0 to 5 { total += 1 }
}
act twice {                     ; what it shares, the program sees
  shares x
  x = x * 2
}
act fib {                       ; doing itself: every doing has its own k and r1
  shares fn fr
  k = fn
  when k < 2 { fr = k } else {
    fn = k - 1  do fib  r1 = fr
    fn = k - 2  do fib  fr = r1 + fr
  }
}
total = 0
walk j from 0 to 4 { do count_up }
say "walks: ", total, " (each of 4 steps did 5)\n"
x = 21
do twice
say "shared: ", x, "\n"
fn = 15
do fib
say "fib 15 = ", fr, "\n"
