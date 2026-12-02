; ed: Ed25519 of a seed (arg 1: 32 bytes) and a message (arg 2): the public key, the signature, and whether the
; signature verifies, and whether it still verifies with one bit of the message changed
use "../ed25519.b"
whole SD u8
make BY 1024
do ed_init
take SD from arg 1
walk i from 0 to 32 { BY[i] = SD[i] }
take MM from arg 2
mn = #MM
do ed_public
do ed_sign
walk i from 0 to 32 { say hex BY[32 + i] 2 }
say " "
walk i from 0 to 64 { say hex BY[64 + i] 2 }
do ed_verify
say " ", vok
when mn > 0 {
  make HM mn
  walk i from 0 to mn { HM[i] = MM[i] }
  make MM mn
  walk i from 0 to mn { MM[i] = HM[i] }
  MM[0] = MM[0] ^ 1
  do ed_verify
  say " ", vok
}
say "\n"
