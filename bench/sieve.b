; sieve: the primes up to N, by Eratosthenes: how many, and their sum
use "common.b"
whole S u8
an = 1  do argnum  n = av
make S n + 1
count = 0
sum = 0
walk i from 2 to n + 1 {
  when S[i] == 0 {
    count += 1
    sum += i
    j = i * i
    walk { close when j > n  S[j] = 1  j += i }
  }
}
say count, " ", sum, "\n"
