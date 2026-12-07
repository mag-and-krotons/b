# B

B is a foundation for computing, from one act: a text is read against what is held; what does not stand there is its
remainder; the text comes back from the two alone. From that act come the language, the self-hosting compiler, the boot
of a bare machine (no Linux, no C), the store that survives reboots, the exact merge of texts held as the steps that
made them, and two bare machines meeting over a wire. False texts are refused. Two steps under one name, made
differently, are reported, not hidden. Nothing is searched or fitted: no hashes tuned, no parameters. Nodes agree with
no centre.

The whole stack is 12,046 lines, in 58 files of `.b`, `.sa` and `.s`:

    find . -type f \( -name '*.b' -o -name '*.sa' -o -name '*.s' \) -not -path './examples/*' | sort | xargs wc -l

(That count is this repository, tests, `sim/names.b` and `tools/unpack.b` included.) One person can read it, from the
seed to bare metal, with nothing underneath. The trusting-trust question becomes checkable: the compiler, the assembler,
the runtime and the boot are those lines, and the seed rebuilds to the same bytes.

`bin/b` is the one binary here, the seed: 183,731 bytes, sha256
`727d7ac6588c70bccc053ec825094c97bfa0c737587e99371182607cc167b2d8` (`sha256sum bin/b`). Built from `b.b` by itself, and
then again by that result, it is `bin/b` again:

    bin/b b.b b2 && ./b2 b.b b3 && cmp b2 bin/b && cmp b3 bin/b && echo the same bytes

    bin/b PROGRAM.b PROGRAM                         # B -> B assembly -> machine code, in one B program
    bin/b bcc.b bcc && ./bcc PROGRAM.b PROGRAM.s    # the B assembly itself, to read (bas.b assembles it alone)
    bin/b sa.b sa && ./sa . PROGRAM.sa PROGRAM      # the structure's assembly into machine code
    bin/b tests/self.b self && ./self               # B checked by itself: nothing but bin/b and this repository

Needs x86-64 Linux (`bin/b` is a static x86-64 ELF); that is all for the lines above. The checks of the machine itself
(below) also need QEMU: `sudo apt-get install qemu-system-x86` (the program is `qemu-system-x86_64`).

## Checking

    bin/b tests/self.b self && ./self

It takes about 25 seconds and ends `B checked by itself: every check passed`, exit status 0. It looks for
`qemu-system-x86_64` on PATH, then in /usr/bin, /usr/local/bin, /opt/homebrew/bin, /bin and
/run/current-system/sw/bin. Without QEMU it ends `every check passed except the machine itself: QEMU is not here`, exit
status 1: the machine checks were not made.

`bin/b` is the one binary here, the seed. Its sha256 is

    727d7ac6588c70bccc053ec825094c97bfa0c737587e99371182607cc167b2d8

(`sha256sum bin/b`; 183,731 bytes). B built from `b.b` by `bin/b`, and built again by that, is `bin/b` again:

    bin/b b.b b2 && ./b2 b.b b3 && cmp b2 bin/b && cmp b3 bin/b && echo the same bytes

`tests/self.b` makes this check first.

## The language

`bcc.b` says it at its top: wholes (regions of positions of 8, 16, 32 or 64 bits), positions, walks that only add,
closing, acts with names of their own, files and directories, other programs run, streams between nodes, and B
directly on Linux: `sys` (a system call), `@W` (where a whole begins) and `view` (a whole of any memory). The assembly
is said at the top of `as/defs.b`.

B builds B: `bin/b` is `b.b` (the compiler `cc/` and the assembler `as/` in one program, the assembly passed in memory),
and it rebuilds itself to the same bytes. `bin/b` is B's only seed.

## The structure

- `band.b`: positions (n mod 3, n mod 4), closing at 12; the twelfth turn ζ, ζ⁴ = ζ² − 1, held exactly; a walk turns each
  step by its own twist and sums them; what does not come back is its remainder.
- `closure.b`: a text read on the structure: around each position the walks arriving and leaving (half a lap away), their
  remainders where the position stands; read at the longest walk that closes.
- `grow.b`: the same, the whole growing as it reads.
- `know.b`: what is held, on the structure: a text read against it, known where one symbol stands, new where nothing closes.
- `ask.b`: where a text stands in what is held: its parts standing one after another, and what follows there.

## The base (`base.b`)

The structure is the base. A position on the band is its place (of 3) and its quarter (of 4), held together as one
pair, closing at 12; a value is positions band upon band, the lowest first, a lap carried onto the next band at each
closing. Every operation is taken from the band by walking it from home, never from binary arithmetic: the step and
its lap; adding (one pair walked the other's steps on); taking away (the rest of the lap added); times (one pair
walked the other's times); the order of the band. Values add, take away, multiply, keep their order, and are read and
written in decimal through these alone (`tests/base.b`: on 3000 pairs of values, every law holds).

## The structure's assembly (`sa.b`, `sam.s`, `sart.b`)

Instructions on 16 registers, each a value band upon band with its side (at home and above, or below):

    SET R n   MOVE R A   STEP R   ADD R A B   TAKE R A B   TIMES R A B   TURN R
    HOME A L   BEFORE A B L   SAME A B L   WALK R N L   JUMP L   L:   SAY A   SAYT "text"   END

    READ R A k   WRITE R A k   READP R A k   WRITEP R A k   LOAD R A   STORE R A   BANDS R k   HIGH R k
    DO L   BACK   USE "file"   ARG R A k
    LISTEN S P T L   REACH S A P L   PASS S A N L   HEAR S A R L   PART S

`TURN R` turns the twist held in R .. R+3 (over 1, ζ, ζ², ζ³) by ζ, with ζ⁴ = ζ² − 1. `sa` turns a program into
machine code: its jumps are the machine's. A register is 4 machine words, a band's pair in 4 bits, 16 bands to a word;
a cell 8 bands in 32 bits. STEP, ADD, TAKE, TIMES, TURN, MOVE, HOME, BEFORE, SAME, WALK, LOAD, STORE and BANDS are the
machine's own code (`sam.s`, in B's assembly): two bands at a time, read from tables the band is walked into at the
start (`MA` adding, `MK` taking, `MP` times, `OB` the order). Saying a value, files and streams are the runtime
`sart.b`, compiled by B's own compiler; all assembled by B's assembler. `tests/first.sa`: factorials to 30!, F(100), values below home, and the
twist home after 12 turns (ζ⁶ = −1). A memory of 8,388,608 cells (each up to 8 bands); texts read in and written out, a
file's bytes becoming positions by a walk from home (`tests/copy.sa`: a text turned around twice is the same). Where
a text stands, its walk on the structure, on the assembly (`tests/walk.sa`), the same as `band.b`'s walk. A file of
positions (`READP`, `WRITEP`): each value its count of bands, then its bands, two positions to a byte. `BANDS R k`
keeps a value's lowest k bands, `HIGH R k` what is above them; `USE "file"` takes a part written once (each once).

Streams between nodes: `LISTEN` and `REACH` give a stream (to L if no one); `PASS` puts cells onto it as positions
with their end after them (15 where the next value's count would be), `HEAR` takes positions until their end (to L if
the stream broke or what came is not positions); `PART` ends it. `ARG R A k` takes a program argument as positions.

The kernel's programs are in `k/`: this is the current kernel. The older one, in B itself (`hold.b`, `rem.b`, `node.b`,
`know.b`), is kept as it is and is described after it. Parts written once and taken in with `USE`: `name.sa` (a text's name), `names.sa`
(what a store holds, in its names' order, and the state), `remr.sa` (a remainder), `unremr.sa` (a text again from
one). The cells are laid out once for all of them: the store from 0, what is held from 2,000,000, the chains from
4,000,000, the buckets from 6,000,000, a text from 6,300,000 (300,000 symbols at most), the names from 6,600,000,
what is worked from 7,100,000, what passes on a stream from 7,200,000.

A text's remainder on the assembly (`k/rem.sa`, `k/unrem.sa`, `k/remr.sa`), as the structure reads a text
(`band.b`, `closure.b`, `ask.b`): around each position the 4 symbols arriving and the 4 leaving, half a lap away; a walk
of 4 is its stretch exactly, so two walks close at one place exactly where the 4 on each side are the same. Every
place in what is held stands where its walks close (the first stays); each position of the text is read where its
walks close, at one place or nowhere: nothing is searched. From where it closes the positions stand one after another
while what is held goes on as the text does: a part. What stands nowhere is given as it is. The text is made again
from what is held and the remainder alone. Where a walk stands in the cells is its coordinates laid band upon band, two
bands each, closed at the cells' room (12^6): a choice the room makes, not the structure.

What a node holds, on the assembly (`k/steps.sa`), as the simulation of names found it must be (`sim/names.b`: six
ways of naming through 22 situations): a text is held as the steps it was made by. A name is given, by whoever puts
the text; a step is named by the node that made it and how many steps it has made. A step is made from the step before
it under the name (or from nothing); one made from two texts made apart is made from both; taking a text out is a step
to nothing. A step holds its remainder against the text it was made from. Under a name, the steps nothing was made from
are its ends: one end is its text; two are texts made apart, until one is made from both.

    put STORE NODE NAME FILE STORE-AFTER     a step (the same text again: nothing)
    out STORE NODE NAME STORE-AFTER          a step to nothing
    look STORE                               the steps held; each name and its ends
    text STORE NAME FILE                     a name's text, made again from its steps
    node STORE listen PORT SECONDS           meet whoever arrives, until a meeting changes nothing
    node STORE reach A.B.C.D PORT

Nodes meeting (`k/node.sa`): each passes which steps it holds; each gives every step the other lacks, each after what
it was made from. A step is taken if it is not held already, what it was made from is held, and its remainder reads
against that text. `tests/liar.sa` gives a step made from one not held, a step whose remainder does not read, and one
as it should be: only the last is taken.

## The older kernel, in B (`hold.b`, `rem.b`, `node.b`)

The three parts that follow are the kernel as B first held it, written in B itself. They are kept as they are and
`tests/self.b` still checks them. The kernel in `k/` above is the current one.

## What a node holds (`hold.b`)

A text is named by where each of its symbols stands on the structure: at every position the walks of 4 arriving and
4 leaving (half a lap away), their remainders, and the symbol there, folded in order, and the text's length. At rest a
store is a directory of texts, each under its name; a file whose text does not give its name is not held. The state:
the names held, in order, folded.

## A text's remainder (`rem.b`)

Every place in what is held is reached by the 4 symbols that arrive there, walked on the structure (for a walk of 4 the
remainder is the walk itself, exact). A text is read through what is held: at each position, the places its last 4
symbols arrive at; standing at one, one step ahead while the held text goes on as the text does; the place it goes on
longest from is where it stands. Its remainder is the parts that stand (where, how long) and the symbols that stand
nowhere, as they are; the text comes back from what is held and its remainder alone, and its name says it came back
whole. On the 24 texts `*.b cc/*.b as/*.b`, each against all the others: every one back whole, 235,173 symbols as 194,491
bytes; `sa.b` with every 40th line from the 7th changed, 23,199 symbols, as 427 bytes:

    bin/b node.b node && bin/b tests/rem.b trem && mkdir st && ./node st put *.b cc/*.b as/*.b
    awk 'NR%40==7{print "-- changed --";next}1' sa.b > sa_edited
    ./trem st sa_edited

(`tests/self.b` does the same on all of the repository's texts, and its numbers change with them.)

The remainder is positions, two to a byte, with nothing after it that codes them: it is not a compressor. For the same 24
texts, `cat *.b cc/*.b as/*.b | xz -9e | wc -c` gives 51,060 bytes (xz 5.8.1).

## Nodes meeting (`node.b`)

    node STORE put FILE ...           hold those texts
    node STORE look                   how many texts, how many symbols, the state
    node STORE listen PORT SECONDS    meet whoever arrives, again after each, until a meeting changes nothing
    node STORE reach A.B.C.D PORT     reach a node

Each says the names it holds; what both hold is the base; each gives the other every text it lacks as its remainder
against the base, the one that reached first giving first; a text is taken only if, made again, it gives the name it
came under. Both leave in one state.

## The machine itself (`boot.b`, `bare.s`)

    bin/b boot.b boot && ./boot PROGRAM.s IMAGE      # B assembly into an image the machine starts, no Linux under it
    ./sa . PROGRAM.sa PROGRAM.s                       # the structure's assembly as B assembly, for boot
    qemu-system-x86_64 -m 1024 -kernel IMAGE -serial stdio -display none -device isa-debug-exit,iobase=0xf4,iosize=0x04

QEMU's exit status is 1 when the program ends as it should (what the program writes to the port 0xf4 is how the machine
ends: QEMU gives `(that << 1) | 1`). In what follows, `Q` is the part all the lines have in common, and `sa` and `boot`
are built as above:

    Q="qemu-system-x86_64 -m 1024 -display none -no-reboot -device isa-debug-exit,iobase=0xf4,iosize=0x04"
    bin/b sa.b sa && bin/b boot.b boot
    for p in put look text node; do ./sa . k/$p.sa $p.s && ./boot $p.s $p.img; done     # put.img look.img text.img node.img
    for p in put look text node; do ./sa . k/$p.sa k$p; done                             # kput klook ktext knode, under Linux
    bin/b tools/unpack.b unpack                      # the files a machine passes out, as files

The image is loaded as Multiboot says. Its first bytes take the machine from 32-bit mode without paging to 64-bit mode
(the first gigabyte mapped as it is), move the data to its place, and start the program. What B asks of the machine
(memory, saying, the end) is answered in the image itself (`bare.s`): the machine's syscall is pointed there, so a
program B or sa made runs unchanged. B's assembler speaks to the machine's ports (`OUTB`, `INB`), waits (`HLT`), and
writes any machine byte (`BYTE`). The program's arguments are the boot command line, word by word; its files are those
the boot loader brings (each named by its first word) and those it writes, kept in the machine's memory and passed
out at the end on the second serial line (its name, a 0, its size in 8 bytes, its bytes).

    ./sa . k/rem.sa rem.s && ./boot rem.s rem.img
    $Q -kernel rem.img -append "held text rm" -initrd "held,text" -serial stdio -serial file:written
    ./unpack written out_                            # out_rm: the remainder (`tools/unpack.b`)

When the machine has a disk (the first IDE disk), its files are kept there across boots: one after another as the
second serial line passes them, after 8 bytes saying how many bytes they take; read at the start (files the boot
loader brings are kept over them) and written back at the end. A store put on one boot is looked at, and its texts
made again, on later boots with nothing brought:

    : > store && head -c 8388608 /dev/zero > disk.img          # an empty store; a disk of 8,388,608 bytes
    $Q -kernel put.img -append "store 1 x README.md store" -initrd store,README.md -serial stdio \
        -drive file=disk.img,format=raw,if=ide,index=0
    $Q -kernel look.img -append "store" -serial stdio -drive file=disk.img,format=raw,if=ide,index=0
    $Q -kernel text.img -append "store x xout" -serial stdio -serial file:xout.w -drive file=disk.img,format=raw,if=ide,index=0
    ./unpack xout.w d_                               # d_xout is README.md

A stream is a wire: the third serial line, to another machine (QEMU joins two machines' lines over a socket; real
machines, a cable). Two machines running `node.sa` meet over it as two nodes meet under Linux:

    : > empty && ./kput empty 1 y band.b A && ./kput empty 2 z base.b B      # two stores, a step each
    $Q -kernel node.img -append "A listen 1 5" -initrd A -serial file:A.log -serial file:A.out \
        -serial tcp:127.0.0.1:5600,server=on,wait=on &
    sleep 1
    $Q -kernel node.img -append "B reach 127.0.0.1 1" -initrd B -serial file:B.log -serial file:B.out \
        -serial tcp:127.0.0.1:5600
    wait
    ./unpack A.out A_ && ./unpack B.out B_           # A_A and B_B: each store, as the machine wrote it back
    ./klook A_A && ./ktext A_A z ztext               # both steps held; ztext is base.b

`tests/hello.s` says its words on the serial line; `tests/first.sa` gives on the machine itself exactly what it gives
under Linux; `copy.sa` and `rem.sa` write there exactly what they write under Linux, and `unrem.sa`, in another boot,
makes the edited text again from that remainder; two machines meet over the wire, each given the steps it lacked; a store is kept on the machine's own disk across
boots.

## B checks itself

`tests/self.b`: B rebuilds itself to the same bytes; the language (every act once, names of their own, refusals, a file
used again taken once, a taken whole its own); B on Linux; the structure; a store of the repository's texts (named the
same twice, an altered file not held); every text's remainder against all the others, back whole; two nodes meeting
into one state with every text the same bytes, a text under a name it does not give never held; one node listening
while three arrive in turn, stopping when a meeting changes nothing.

## P-arity: the half turn in the whole numbers

The sign a number acquires under its own half turns is its P-arity: each prime a half turn, so the P-arity of n is
(−1)^Ω(n), Liouville's λ. Three programs read it with whole numbers only.

    bin/b examples/parity_closure.b c && ./c     # the P-arities from closure alone, no primes; the walk at its centre
    bin/b examples/parity_centre.b r && ./r      # the walk resolved at the centre of its half turn, to 10^8
    bin/b examples/parity_shares.b s && ./s      # Mathlib's RiemannHypothesis in whole numbers and ratios

Each number's walk over its divisors comes home to 0, except when n stands at the centre of its own half turn
d ↔ n/d (a square), where it resolves to 1. So λ(n) = [n a square] − Σ λ(d) over the divisors below n, with no
prime named, and it equals (−1)^Ω(n) at every n ≤ 10⁶. Read through the far end of the exchange, the walk at x is the
count of centres less the walk at every x/b: L(x) = ⌊√x⌋ − Σ_{b≥2} L(⌊x/b⌋), held at every x ≤ 20,000.

Resolved at the centre √x, the b ≥ 2 read the walk above the centre and below it; each side carries far more than the
centres (1,354,210 and 1,368,094 at 10⁸), and what the two leave stays with the count of centres (13,884 against
10,000), exactly at every power of ten to 10⁸.

Mathlib's `RiemannHypothesis` says that at every closing of ζ's walk the mirror does not force, the share is 1/2. Held
as exact fractions at the first five heights and shares 2/5, 1/2, 3/5: the two ends' shares F = ρ/(ρ−1) and
R = 1/(1−ρ) close it together at every share (F + R = 1); they are equal in size, and the half turn s ↦ 1 − s̄ carries
the closing to itself, only at 1/2. `examples/parity_*.expected` is what each program gives.

## The boy who knew infinity

Srinivasa Ramanujan wrote 1 + 2 + 3 + ⋯ = −1/12. B reads that sum with the one act: the terms (or the partial
sums) are the text; the held part is what stands (the area under a cutoff); what does not stand there is the
remainder.

A sharp cut, the text S(N) = 1 + ⋯ + N against N²/2, leaves N/2: the half-step of a one-sided cut. The constant
is hidden: the origin gives −1/12, the cut end gives +1/12, and they cancel. Against N²/2 + N/2 the remainder is 0.

A smooth cut leaves the origin's constant alone. For f(x) = (1 − x)^k, k ≥ 2, the remainder is −1/12 at every N,
with only a term in 1/N² changing (for k = 2 that term is 0, and the remainder is exactly −1/12). A cut that still
has a kink at the end, (1 − x), leaves −1/6: both ends contribute. Moving the terms to n + a leaves −B₂(a)/2,
with B₂(a) = a² − a + 1/6: a = 0 gives −1/12, a = 1/2 gives 1/24.

The Bernoulli numbers come from the sum of C(m+1, j) B_j for j ≤ m being 0, with B₀ = 1: B₁ = −1/2, B₂ = 1/6. The
origin's constant is −B₂/2! · g'(0) = −1/12, for g(x) = x.

Through the mirror s ↔ 1 − s,

    ζ(s) = 2^s π^{s−1} sin(π s / 2) Γ(1 − s) ζ(1 − s)

at s = −1, with ζ(2) = π²/6: ζ(−1) = 2⁻¹ · π⁻² · sin(−π/2) · Γ(2) · ζ(2) = −1/12. The π² from ζ(2) cancels
against π^{s−1} = π⁻². sin(−π/2) is taken from the band: ζ⁹ = −ζ³, a quarter turn back, so sin(−π/2) = −1. ζ⁶ is
the π phase shift, (−1, 0, 0, 0). π itself is not a value in B; it is carried as a power, and only the
cancellation of those powers is computed.

    bin/b examples/ramanujan.b ramanujan && ./ramanujan

    N 10  text S(N) 55  remainder against N^2/2: 5  against N^2/2 + N/2: 0
    k 2  N 10  remainder -1/12   (remainder + 1/12) * N^2 = 0
    k 2  N 100  remainder -1/12   (remainder + 1/12) * N^2 = 0
    k 2  N 500  remainder -1/12   (remainder + 1/12) * N^2 = 0
      B_2 = 1/6
      the constant at the origin, -B_2/2! * g'(0) with g(x) = x, g'(0) = 1: -1/12
      zeta(-1) = 2^-1 * pi^-2 * (-1) * Gamma(2) * zeta(2) = -1/12 pi^0

The exponential, Gaussian and bump cuts (e^{−n/N}, e^{−(n/N)²}, and a smooth bump that is zero past the cut) were
run outside B, because B holds whole numbers and their fractions: each leaves the same constant −1/12, with only
a term in 1/N² changing. `examples/ramanujan.expected` is what the program itself gives.

The boy was right. For Srinivasa Ramanujan, who knew infinity, from his countryman, Abhijit Singh.

## Neither spooky nor a distance

One construction is read by two observers half a lap apart. The pair is one band: the one who reads at a turn a, the
other at a turn b, and ζ⁶ between them. The joint turn is J = ζ^(6+a−b). `examples/entangle.b` runs it on `band.b`,
every number held exactly as (p + q√3)/d over the band's basis 1, z, z², z³.

The reading is forced. Take any reading f of the band, a combination of the basis by whole numbers and their
fractions. Equal contributions, f(ζ^k) = f(ζ^−k), and the half lap, f(1) = 1 and f(ζ⁶) = −1, fix f at every turn but
30°: 1, 1/2, 0, −1/2, −1 (seven equations, rank 3 of 4; one value t = f(ζ) is left, and the turns 30°, 150°, 210°,
330° stand as t or −t). The lap fixes t: the double turn of 30° is the turn of 60°, so 1/2 = 2t² − 1, t = ±√3/2, and
the one that lies between f(1) = 1 and f(ζ²) = 1/2 is +√3/2. So f is Re J = (J + J̄)/2, each observer contributing
half. For a reading real in J, E = A Re J + B Im J + C, the same premises leave A = 1, B = 0, C = 0. With each side's
own reading 1/2 and ⟨xy⟩ = E, P(x, y) = (1 + xyE)/4 is the only solution. Then E(a, b) = −cos(a − b), exactly, at all
144 pairs of settings on the twelfth-turns.

CHSH over every choice of four settings on the band: the largest |S| is 1 + √3 ≈ 2.7321, reached by 288 of them (the
first, a = 0°, a′ = 60°, b = 30°, b′ = 120°). Finer turns, run outside B, reach 2√2 ≈ 2.8284 (0°, 90°, 45°, 135°).
Parts that each carry their own value (A = sign cos(λ − a), B = −sign cos(λ − b), with λ exact, then drawn on five
seeds, and every way of carrying four answers of ±1) never pass 2: E is a straight line in a − b, not the cosine.
Parts that each answer by chance give half the cosine, and a largest |S| of (1 + √3)/2.

Each side's own reading is exactly 1/2 at all 144 pairs, whatever the other chooses: nothing passes between them. E
depends only on a − b and on the half lap; no distance enters. E is there only when the two records are joined, the
record of the whole arrangement. One record alone is the half reading: + or − at 1/2, with no E in it.

Moving the half lap by 30° or 60° only turns the cosine; the largest |S| stays 1 + √3. Unequal shares, 3/4 and 1/4,
bend E away from a function of a − b, move each side's own reading off 1/2, and lower the largest |S| to 3√3/2 on the
twelfth-turns (√7 on finer turns, outside B); a share of 1 leaves |S| = 2.

    bin/b examples/entangle.b entangle && ./entangle

    t = (0 + 1 r3)/2 = 0.866025   between 1 and f(zeta^2): yes
    f(zeta^k) = Re zeta^k = (zeta^k + zeta^-k)/2 at 12 of 12 turns
    reduced: A = 1, B = 0, C = 0   so E = Re J = (J + conj J)/2
    E(a,b) = -cos(a - b) exactly, over the band's basis: 144 of 144 pairs
    max |S| = (2 + 2 r3)/2 = 2.732050   reached by 288 settings, first a=0 a'=60 b=30 b'=120; settings with |S| > 2: 2400 of 20736
    exactly 1/2 for A and for B, whatever the other's setting: 144 of 144 pairs

The drawn readings come from one stated multiplier and seed, so the output is the same on every run, and
`examples/entangle.expected` is what the program gives, byte for byte. Outside B: the finer turns and 2√2, and the many
response functions, seeds and continuous shifts of the half lap and of the shares (numpy, in Python), because B holds
whole numbers and their fractions, not √2 or a cosine at a drawn angle.

Bohr was right: the outcome belongs to the whole arrangement. For Niels Bohr, who saw it before there was a way to show it.

## Licence

MIT: see `LICENSE`.
