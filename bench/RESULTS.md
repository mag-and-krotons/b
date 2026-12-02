# B against gcc

Each workload is written the same way in B and in C (`bench/NAME.b`, `bench/NAME.c`). B is built by B; C by
gcc 15. Time: the best of 3 runs, in seconds. Memory: peak resident size, MB. Ratio: gcc's time
divided by B's (above 1: B is faster). Machine: AMD Ryzen 7 4800H with Radeon Graphics.

| work | stresses | B | gcc -O2 | gcc -O3 | gcc -O3 native | B vs -O2 | B vs fastest gcc | memory B / C | same result |
|---|---|---|---|---|---|---|---|---|---|
| sieve | streaming stores, a branch per number | 1.97 | 1.92 | 1.86 | 1.92 | 0.97 | 0.94 | 191 / 192 | yes |
| hash | random memory: open addressing, 2^24 slots | 0.89 | 0.93 | 0.96 | 0.97 | 1.04 | 1.04 | 256 / 258 | yes |
| heap | compares and swaps in a loop (heapsort) | 1.17 | 1.27 | 1.13 | 1.15 | 1.09 | 0.97 | 38 / 40 | yes |
| quick | recursion: an act that does itself (quicksort) | 1.90 | 1.68 | 1.75 | 1.74 | 0.88 | 0.88 | 152 / 154 | yes |
| matmul | 32-bit multiply-adds (what vectorizing compilers do best) | 2.77 | 0.90 | 0.93 | 0.62 | 0.32 | 0.22 | 26 / 28 | yes |
| fib | nothing but calls | 0.69 | 0.14 | 0.13 | 0.13 | 0.20 | 0.19 | 0 / 2 | yes |
| sha (224 MB) | 64-bit rotations and adds in a long dependent chain (SHA-512) | 0.99 | 0.79 | 0.78 | 0.75 | 0.80 | 0.76 | 427 / 428 | yes |
| scan (224 MB) | a byte at a time with branches (lines, words, a hash) | 0.61 | 0.53 | 0.53 | 0.52 | 0.87 | 0.85 | 213 / 215 | yes |

## What it says

B is level with gcc where memory decides: the sieve, the hash table and heapsort run within 0.94 to 1.04 of gcc's
fastest, and the count kernel (README) ahead (7.43 against 7.58 s). Where the processor's own work decides, gcc is
faster:

- **Long arithmetic** (SHA-512 0.76): from 0.52, in three steps. A rotation is one `ror`. The other side of an operation
  waits in a free register, not on the stack. Values are computed straight into the register they go to: an
  assignment to a position held in a register is computed in that register (when nothing on the way reads it), the
  computed side of an operation goes straight into its free register, and into a position's register the left side
  goes first and every right side through r0, so a long sum like SHA-512's `t1 = h + S1 + ch + K + W` needs no other
  register at all. A round went from 76 instructions to 59, its pushes and pops from 11 to 2; outside acts, r5 holds a
  position too (eleven registers instead of ten). What is left: a round has 14 values alive and B holds 11 in
  registers, so `h` and `t2` still pass through memory every round, on the chain that decides the time.
- **Acts that do themselves** (quicksort 0.88): from 0.61, by registers for acts.
- **Nothing but calls** (fib 0.19): what an act is given and gives back travels through the program's memory; closing
  this needs acts that take and give values in registers, a change to the language.
- **Many lanes at once** (matmul 0.22 to 0.32): gcc vectorizes the inner loop even at -O2; B does one at a time.
- **A byte at a time with branches** (scan 0.85).

Memory is the same: the same data in the same layout, B a couple of MB lower everywhere (no C library).

So B is not faster than C in general. It matches gcc on memory-bound loops and is ahead on the kernel's own work; it
is slower on calls, long arithmetic and vectorizable loops. Next, in order of what each would gain: acts that take and
give values in registers (a change to the language); vector instructions for walks over wholes; holding more of a
walk's values by spilling the least used ones only where they are used.
