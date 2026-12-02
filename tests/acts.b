; acts: the system's acts of the language, once each.   acts DIR PORT ROLE   (ROLE 1: listen; 2: reach)
whole A u64
whole B u64
whole D u64
whole P u8
whole L u8
whole R u8
whole W u8
whole X u8

; merge
make A 5
make B 4
A[0] = 1  A[1] = 3  A[2] = 3  A[3] = 9  A[4] = 20
B[0] = 2  B[1] = 3  B[2] = 9  B[3] = 30
merge D A B
say "merge:"
walk i from 0 to #D { say " ", D[i] }
say "\n"

; the arithmetic shift
v = 0 - 40
say "shift: ", (v >>> 3) + 10, " ", v >>> 63, " ", 40 >>> 2, "\n"

; name, path, give, take, list
name P from arg 1
say "name: ", #P, " bytes\n"
make W #P + 16
walk i from 0 to #P { W[i] = P[i] }
W[#P] = 47  W[#P + 1] = 120  W[#P + 2] = 0               ; DIR/x
make X 3
X[0] = 111  X[1] = 107  X[2] = 10
give X 3 to path W secret
take R from path W
say "path: ", #R, " bytes, ", R[0], R[1], "\n"
make L 1
W[#P] = 0
list L from path W
k = 0
q = 0
walk {
  close when q >= #L
  when L[q + 19] == 120 and L[q + 20] == 0 { k += 1 }
  q += L.2[q + 16]
}
say "list: x found ", k, "\n"

; random
random R 32
z = 0
walk i from 0 to 32 { z = z | R[i] }
say "random: ", #R, " bytes, not all zero ", z > 0, "\n"

; meet: one listens, the other reaches; each passes 5 bytes and hears the other's
make X 5
role = 0
name R from arg 3
role = R[0] - 48
port = 0
name R from arg 2
walk i from 0 to #R { port = port * 10 + R[i] - 48 }
when role == 1 { meet c listen port for 10 } else { meet c reach 0x7f000001 port }
when c == 0xffffffffffffffff { say "meet: not met\n"  end 2 }
walk i from 0 to 5 { X[i] = 64 + role * 10 + i }
pass X 5 to c
hear R 5 from c
part c
say "meet: heard"
walk i from 0 to 5 { say " ", R[i] }
say "\n"
meet c reach 0x7f000001 1
say "meet: nobody at port 1 ", c == 0xffffffffffffffff, "\n"
