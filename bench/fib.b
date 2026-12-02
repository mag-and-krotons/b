; fib: fib(N) by doing itself, twice a call
use "common.b"
act fib {
  shares fn fr
  local k r1
  k = fn
  when k < 2 { fr = k } else {
    fn = k - 1  do fib  r1 = fr
    fn = k - 2  do fib  fr = r1 + fr
  }
}
an = 1  do argnum
fn = av
do fib
say fr, "\n"
