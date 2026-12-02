; recursion: fib by doing itself, a walk inside, and the caller's names untouched
act fib {
  shares fn fr
  local k r1
  k = fn
  when k < 2 { fr = k } else {
    fn = k - 1  do fib  r1 = fr
    fn = k - 2  do fib  fr = r1 + fr
  }
}
act sumto {
  shares sn sr
  local m acc i
  m = sn
  acc = 0
  walk i from 0 to m { acc += i  when i == 3 and m > 4 { sn = 4  do sumto  acc += sr } }
  sr = acc
}
fn = 20
do fib
say "fib 20 = ", fr, "\n"
sn = 10
do sumto
say "sumto = ", sr, "\n"
