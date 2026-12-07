; sa: the structure's assembly. A program is instructions on 16 registers (R0 .. R15), each a value held band upon
; band on the structure (base.b); every operation is the base's own. sa turns it into machine code: the program's
; jumps are the machine's, its operations the runtime's (sart.b, compiled by B's own compiler), both assembled by B's
; assembler. Nothing else takes part.
;   sa HOME PROGRAM.sa PROGRAM        (HOME: where base.b and sart.b are)
;   sa HOME PROGRAM.sa PROGRAM.s      the B assembly, not assembled (for boot.b: the machine itself)
;
;   SET R n          R := n (decimal, a - before it below home), put on the structure as the program is assembled
;   MOVE R A         R := A
;   STEP R           R one step on (a lap carried)
;   Each value has its side: at home and above, or below (SET R -n)
;   ADD R A B        R := A + B          TAKE R A B   R := A - B          TIMES R A B   R := A * B
;   TURN R           the twist R, R+1, R+2, R+3 (over 1, zeta, zeta^2, zeta^3; zeta^4 = zeta^2 - 1) turned by zeta
;   HOME A L         to L if A is at home                  BEFORE A B L   to L if A comes before B
;   SAME A B L       to L if A and B are the same          WALK R N L     R one step on; back to L while R is before N
;   JUMP L           to L          L:   a place in the program
;   SAY A            A written in decimal                  SAYT "text"    the text (\n a new line)
;   READ R A k       the text named by the program's argument k into the cells from A on; R: how many symbols
;   WRITE R A k      R cells from A on to the file named by argument k, a byte each
;   READP R A k      a file of positions into the cells from A on; R: how many values
;   WRITEP R A k     R cells from A on to the file named by argument k as positions: each value as how many bands
;                    it has (a pair), then those bands; a pair is 4 bits, two to a byte
;   LOAD R A         R := the cell at A                    STORE R A      the cell at A := R (its lowest 8 bands)
;   DO L             go to L, and come back here at its BACK   BACK           back to where the DO was
;   BANDS R k        R closed at k bands (what lies above them dropped)
;   HIGH R k         R without its lowest k bands
;   ARG R A k        the program's argument k into the cells from A on, each byte a position; R: how many
;   LISTEN S P T L   S := a stream: whoever arrives at port P within T seconds; to L if no one does
;   REACH S A P L    S := a stream to the node at address A (a.b.c.d as ((a*256 + b)*256 + c)*256 + d), port P;
;                    to L if it is not there
;   PASS S A N L     N cells from A on onto the stream S as positions, and their end; to L if the stream broke
;   HEAR S A R L     from the stream S the positions until their end into the cells from A on; R: how many; to L if
;                    the stream broke or what came is not positions
;   PART S           the stream's end
;   SAYB A N         N cells from A on, said as bytes
;   USE "file"       that file's lines, here (its path from the program's own place); each file once
;   END              the end
; Comments start with ';'.
use "base.b"
use "cc/front.b"
use "cc/parse.b"
use "cc/gen.b"
use "cc/stmt.b"
use "cc/acts.b"
use "as/defs.b"

whole SAH u8        ; where base.b and sart.b are
whole SAS u8        ; the program's text
whole SAO u8        ; where the program goes, and a 0
whole ASB u8        ; the assembly written
whole SAT u8        ; a piece of it
whole SKO u64       ; this line's tokens: where each begins, how long
whole SKL u64
whole SAD u8        ; the texts SAYT writes, one after another; where each begins, how long
whole SDO u64
whole SDL u64
whole SAD2 u8        ; a name, kept while CALL is written
whole SNEW u8        ; the program's text, the files it uses taken in
whole SGROW u8
whole SUP u8         ; a used file's path
whole SUF u8         ; a used file's text
whole SUSED u8       ; the files taken in, each a path and a 0
whole SAP u8        ; sam.s's path
whole SAM u8        ; sam.s: the structure's assembly on the machine

act a_t {  ; SAT appended
  shares nas
  walk j from 0 to #SAT { ASB[nas + j] = SAT[j] }
  nas += #SAT
}
act a_n {  ; an, in decimal
  shares an nas
  v = an
  nd = 0
  make SAT 24
  walk { SAT[nd] = 48 + v % 10  nd += 1  v = v / 10  close when v == 0 }
  walk j from 0 to nd { ASB[nas + j] = SAT[nd - 1 - j] }
  nas += nd
}
act a_nl {
  shares nas
  ASB[nas] = 10
  nas += 1
}
act a_line {  ; SAT and the line's end
  shares nas
  do a_t
  do a_nl
}
act a_tok {  ; token at, as it is written
  shares at nas
  walk j from 0 to SKL[at] { ASB[nas + j] = SAS[SKO[at] + j] }
  nas += SKL[at]
}
act a_label {  ; "Sl_" and the label token at
  shares at nas
  text SAT "Sl_"  do a_t
  do a_tok
}
act sa_err {  ; what cannot be read, on which line
  shares sline
  say "sa: line ", sline, ": ", raw SAT #SAT, "\n"
  end 1
}
act sreg {  ; rg: the register token at names (R0 .. R15)
  shares at rg sline
  rg = 16
  when SKL[at] >= 2 and SKL[at] <= 3 and SAS[SKO[at]] == 82 {
    v = 0
    ok = 1
    walk j from 1 to SKL[at] { c = SAS[SKO[at] + j]  when c < 48 or c > 57 { ok = 0 }  v = v * 10 + c - 48 }
    when ok == 1 and v < 16 { rg = v }
  }
  when rg == 16 { text SAT "a register is R0 .. R15"  do sa_err }
}
act want {  ; this line has wn tokens
  shares nst sline wn
  when nst != wn { text SAT "not the right number of things on this line"  do sa_err }
}
act set_i {  ; the runtime's sa_i := rg
  shares an nas rg
  text SAT "SET r0 "  do a_t  an = rg  do a_n  do a_nl
  text SAT "STORE8 - - 1 V_sa_i r0"  do a_line
}
act set_k {
  shares an nas rg
  text SAT "SET r0 "  do a_t  an = rg  do a_n  do a_nl
  text SAT "STORE8 - - 1 V_sa_k r0"  do a_line
}
act set_j {
  shares an nas rg
  text SAT "SET r0 "  do a_t  an = rg  do a_n  do a_nl
  text SAT "STORE8 - - 1 V_sa_j r0"  do a_line
}
act m_r {  ; machine register mr := rg (sam.s reads r6 k, r7 i, r2 j)
  shares an mr nas rg
  text SAT "SET r"  do a_t  an = mr  do a_n  text SAT " "  do a_t  an = rg  do a_n  do a_nl
}
act m_add {  ; k := i + j (mneg 0) or i - j (1): registers mk, mi, mj
  shares an mi mj mk mneg mr nas rg
  mr = 6  rg = mk  do m_r
  mr = 7  rg = mi  do m_r
  mr = 2  rg = mj  do m_r
  text SAT "SET r1 "  do a_t  an = mneg  do a_n  do a_nl
  text SAT "CALL M_add"  do a_line
}
act m_move {  ; register mk := mi
  shares mi mk mr nas rg
  mr = 6  rg = mk  do m_r
  mr = 7  rg = mi  do m_r
  text SAT "CALL M_move"  do a_line
}
act m_jump {  ; to label token at when r0 is fv
  shares an at fv nas
  text SAT "CMPI r0 "  do a_t  an = fv  do a_n  do a_nl
  text SAT "JE "  do a_t  do a_label  do a_nl
}
act call_t {  ; CALL A_ and SAT's name
  shares nas
  make SAD2 #SAT
  walk j from 0 to #SAT { SAD2[j] = SAT[j] }
  text SAT "CALL A_"  do a_t
  make SAT #SAD2
  walk j from 0 to #SAD2 { SAT[j] = SAD2[j] }
  do a_line
}

act jump_f {  ; to label token at when sa_f is fv
  shares an at fv nas
  text SAT "LOAD8 r0 - - 1 V_sa_f"  do a_line
  text SAT "CMPI r0 "  do a_t  an = fv  do a_n  do a_nl
  text SAT "JE "  do a_t  do a_label  do a_nl
}

act line_tokens {  ; SAS[ls0 .. le0): its tokens (a "text" one token, its quotes kept); a ';' outside quotes ends it
  shares le0 ls0 nst
  nst = 0
  q = ls0
  walk {
    close when q >= le0
    c = SAS[q]
    when c == 59 { close }
    when c == 32 or c == 9 or c == 13 { q += 1  next }
    st = q
    when c == 34 {
      q += 1
      walk { close when q >= le0  when SAS[q] == 92 { q += 2  next }  close when SAS[q] == 34  q += 1 }
      q += 1
    } else {
      walk { close when q >= le0  c = SAS[q]  close when c == 32 or c == 9 or c == 13 or c == 59  q += 1 }
    }
    SKO[nst] = st
    SKL[nst] = q - st
    nst += 1
  }
}

act tok_is {  ; sti: token at is the text in SAT
  shares at sti
  sti = 0
  when SKL[at] == #SAT {
    sti = 1
    walk j from 0 to #SAT { when SAS[SKO[at] + j] != SAT[j] { sti = 0  close } }
  }
}

act sa_line {  ; the instruction on this line
  shares an at fv le0 ls0 mi mj mk mneg mr na nas nb nr nsd nsdt nst ntx rg sline sti vd wn
  local op a b d ins sg o k c wv b0
  do line_tokens
  when nst > 0 {
    at = 0
    ; a place: name:, and what follows it on the line
    when SAS[SKO[0] + SKL[0] - 1] == 58 {
      SKL[0] -= 1
      do a_label
      ASB[nas] = 58
      nas += 1
      do a_nl
      walk k from 1 to nst { SKO[k - 1] = SKO[k]  SKL[k - 1] = SKL[k] }
      nst -= 1
    }
    when nst > 0 {
      ; which instruction: its name, read once
      ins = 0
      at = 0
      text SAT "SET"  do tok_is  when sti == 1 { ins = 1 }
      text SAT "MOVE"  do tok_is  when sti == 1 { ins = 2 }
      text SAT "STEP"  do tok_is  when sti == 1 { ins = 3 }
      text SAT "ADD"  do tok_is  when sti == 1 { ins = 4 }
      text SAT "TAKE"  do tok_is  when sti == 1 { ins = 5 }
      text SAT "TIMES"  do tok_is  when sti == 1 { ins = 6 }
      text SAT "HOME"  do tok_is  when sti == 1 { ins = 7 }
      text SAT "BEFORE"  do tok_is  when sti == 1 { ins = 8 }
      text SAT "SAME"  do tok_is  when sti == 1 { ins = 9 }
      text SAT "WALK"  do tok_is  when sti == 1 { ins = 10 }
      text SAT "JUMP"  do tok_is  when sti == 1 { ins = 11 }
      text SAT "SAY"  do tok_is  when sti == 1 { ins = 12 }
      text SAT "SAYT"  do tok_is  when sti == 1 { ins = 13 }
      text SAT "END"  do tok_is  when sti == 1 { ins = 14 }
      text SAT "TURN"  do tok_is  when sti == 1 { ins = 15 }
      text SAT "READ"  do tok_is  when sti == 1 { ins = 16 }
      text SAT "WRITE"  do tok_is  when sti == 1 { ins = 17 }
      text SAT "LOAD"  do tok_is  when sti == 1 { ins = 18 }
      text SAT "STORE"  do tok_is  when sti == 1 { ins = 19 }
      text SAT "BANDS"  do tok_is  when sti == 1 { ins = 20 }
      text SAT "READP"  do tok_is  when sti == 1 { ins = 21 }
      text SAT "WRITEP"  do tok_is  when sti == 1 { ins = 22 }
      text SAT "DO"  do tok_is  when sti == 1 { ins = 23 }
      text SAT "BACK"  do tok_is  when sti == 1 { ins = 24 }
      text SAT "HIGH"  do tok_is  when sti == 1 { ins = 25 }
      text SAT "ARG"  do tok_is  when sti == 1 { ins = 26 }
      text SAT "LISTEN"  do tok_is  when sti == 1 { ins = 27 }
      text SAT "REACH"  do tok_is  when sti == 1 { ins = 28 }
      text SAT "PASS"  do tok_is  when sti == 1 { ins = 29 }
      text SAT "HEAR"  do tok_is  when sti == 1 { ins = 30 }
      text SAT "PART"  do tok_is  when sti == 1 { ins = 31 }
      text SAT "SAYB"  do tok_is  when sti == 1 { ins = 32 }
      when ins == 0 { text SAT "no such instruction"  do sa_err }
      when ins == 1 {
        wn = 3  do want
        at = 1  do sreg  d = rg
        ; n on the structure: its bands, read by the base; a - before it, below home
        sg = 0
        o = SKO[2]
        ntx = SKL[2]
        when SAS[o] == 45 { sg = 1  o += 1  ntx -= 1 }
        when ntx == 0 { text SAT "SET takes a decimal number"  do sa_err }
        walk j from 0 to ntx { VTX[j] = SAS[o + j]  when VTX[j] < 48 or VTX[j] > 57 { text SAT "SET takes a decimal number"  do sa_err } }
        do v_read
        when na == 0 { sg = 0 }
        when na > 64 { text SAT "a value of more than 64 bands"  do sa_err }
        ; its bands, 16 to a word
        text SAT "LOAD8 r11 - - 1 V_B_SR"  do a_line
        walk w from 0 to 4 {
          wv = 0
          walk m from 0 to 16 { when 16 * w + m < na { wv = wv | (VA[16 * w + m] << (4 * m)) } }
          text SAT "SET r0 "  do a_t  an = wv  do a_n  do a_nl
          text SAT "STORE8 r11 - 1 "  do a_t  an = 32 * d + 8 * w  do a_n  text SAT " r0"  do a_line
        }
        text SAT "LOAD8 r11 - - 1 V_B_SS"  do a_line
        text SAT "SET r0 "  do a_t  an = sg  do a_n  do a_nl
        text SAT "STORE1 r11 - 1 "  do a_t  an = d  do a_n  text SAT " r0"  do a_line
      }
      when ins == 2 {
        wn = 3  do want
        at = 2  do sreg  mi = rg
        at = 1  do sreg  mk = rg
        do m_move
      }
      when ins == 3 {
        wn = 2  do want
        at = 1  do sreg  mk = rg  mi = rg  mj = 20  mneg = 0  do m_add
      }
      op = 0
      when ins == 4 { op = 1 } else when ins == 5 { op = 2 } else when ins == 6 { op = 3 }
      when op != 0 {
        wn = 4  do want
        when op == 3 {
          at = 1  do sreg  mr = 6  do m_r
          at = 2  do sreg  mr = 7  do m_r
          at = 3  do sreg  mr = 2  do m_r
          text SAT "CALL M_times"  do a_line
        } else {
          at = 2  do sreg  mi = rg
          at = 3  do sreg  mj = rg
          at = 1  do sreg  mk = rg
          mneg = op - 1  do m_add
        }
      }
      when ins == 7 {
        wn = 3  do want
        at = 1  do sreg  mr = 7  do m_r
        text SAT "CALL M_home"  do a_line
        at = 2  fv = 1  do m_jump
      }
      op = 0
      when ins == 8 { op = 1 } else when ins == 9 { op = 2 }
      when op != 0 {
        wn = 4  do want
        at = 1  do sreg  mr = 7  do m_r
        at = 2  do sreg  mr = 2  do m_r
        when op == 1 { text SAT "CALL M_cmp"  do a_line  fv = 0 } else { text SAT "CALL M_same"  do a_line  fv = 1 }
        at = 3  do m_jump
      }
      when ins == 10 {
        wn = 4  do want
        at = 1  do sreg  mk = rg  mi = rg  mj = 20  mneg = 0  do m_add
        at = 1  do sreg  mr = 7  do m_r
        at = 2  do sreg  mr = 2  do m_r
        text SAT "CALL M_cmp"  do a_line
        at = 3  fv = 0  do m_jump
      }
      when ins == 11 {
        wn = 2  do want
        text SAT "JMP "  do a_t  at = 1  do a_label  do a_nl
      }
      when ins == 12 {
        wn = 2  do want
        at = 1  do sreg  do set_i  text SAT "sa_say"  do call_t
      }
      when ins == 13 {
        wn = 2  do want
        when SAS[SKO[1]] != 34 { text SAT "SAYT takes a text in quotes"  do sa_err }
        ; its bytes, \n read as a new line, kept to be written as data
        SDO[nsdt] = nsd
        q = SKO[1] + 1
        walk {
          close when q >= SKO[1] + SKL[1] - 1
          c = SAS[q]
          when c == 92 {
            q += 1
            c = SAS[q]
            when c == 110 { c = 10 } else when c == 116 { c = 9 }
          }
          SAD[nsd] = c
          nsd += 1
          q += 1
        }
        SDL[nsdt] = nsd - SDO[nsdt]
        text SAT "SET r7 1"  do a_line
        text SAT "SET r6 St"  do a_t  an = nsdt  do a_n  do a_nl
        text SAT "SET r2 "  do a_t  an = SDL[nsdt]  do a_n  do a_nl
        text SAT "SET r0 1"  do a_line
        text SAT "SYS"  do a_line
        nsdt += 1
      }
      when ins == 15 {
        wn = 2  do want
        at = 1  do sreg
        when rg > 12 { text SAT "TURN takes R0 .. R12: the twist is it and the three after it"  do sa_err }
        b0 = rg
        ; (z0, z1, z2, z3) times zeta: (-z3, z0, z1 + z3, z2), as zeta^4 = zeta^2 - 1; z0 .. z3 kept in 16 .. 19
        walk m from 0 to 4 { mi = b0 + m  mk = 16 + m  do m_move }
        mk = b0 + 2  mi = 17  mj = 19  mneg = 0  do m_add
        mk = b0 + 3  mi = 18  do m_move
        mk = b0 + 1  mi = 16  do m_move
        ; register 16 at home, and z3 taken from it
        text SAT "LOAD8 r11 - - 1 V_B_SR"  do a_line
        text SAT "SET r0 0"  do a_line
        walk w from 0 to 4 { text SAT "STORE8 r11 - 1 "  do a_t  an = 32 * 16 + 8 * w  do a_n  text SAT " r0"  do a_line }
        text SAT "LOAD8 r11 - - 1 V_B_SS"  do a_line
        text SAT "STORE1 r11 - 1 16 r0"  do a_line
        mk = b0  mi = 16  mj = 19  mneg = 1  do m_add
      }
      when ins == 16 or ins == 17 or ins == 20 or ins == 21 or ins == 22 or ins == 25 or ins == 26 {
        wn = 3
        when ins != 20 and ins != 25 { wn = 4 }
        do want
        ; the number last on the line: an argument's place, or how many bands
        at = wn - 1
        k = 0
        walk j from 0 to SKL[at] {
          c = SAS[SKO[at] + j]
          when c < 48 or c > 57 { text SAT "a decimal number here"  do sa_err }
          k = k * 10 + c - 48
        }
        text SAT "SET r0 "  do a_t  an = k  do a_n  do a_nl
        text SAT "STORE8 - - 1 V_sa_n r0"  do a_line
        when ins != 20 and ins != 25 { at = 2  do sreg  do set_j }
        at = 1  do sreg
        when ins == 16 { do set_k  text SAT "sa_read"  do call_t }
        when ins == 17 { do set_i  text SAT "sa_write"  do call_t }
        when ins == 20 {
          ; the bands above k dropped, a word at a time; then home has no side
          text SAT "LOAD8 r11 - - 1 V_B_SR"  do a_line
          walk w from 0 to 4 {
            o = 32 * rg + 8 * w
            when k <= 16 * w {
              text SAT "SET r0 0"  do a_line
              text SAT "STORE8 r11 - 1 "  do a_t  an = o  do a_n  text SAT " r0"  do a_line
            } else when k < 16 * (w + 1) {
              text SAT "LOAD8 r0 r11 - 1 "  do a_t  an = o  do a_n  do a_nl
              text SAT "SET r3 "  do a_t  an = (1 << (4 * (k - 16 * w))) - 1  do a_n  do a_nl
              text SAT "AND r0 r3"  do a_line
              text SAT "STORE8 r11 - 1 "  do a_t  an = o  do a_n  text SAT " r0"  do a_line
            }
          }
          mr = 6  do m_r
          text SAT "CALL M_side"  do a_line
        }
        when ins == 21 { do set_k  text SAT "sa_readp"  do call_t }
        when ins == 22 { do set_i  text SAT "sa_writep"  do call_t }
        when ins == 25 {
          ; the four words shifted down by 4k bits: whole words, then bits
          mr = 6  do m_r
          text SAT "SET r2 "  do a_t  an = (4 * k) / 64  do a_n  do a_nl
          text SAT "SET r1 "  do a_t  an = (4 * k) % 64  do a_n  do a_nl
          text SAT "CALL M_high"  do a_line
        }
        when ins == 26 { do set_k  text SAT "sa_arg"  do call_t }
      }
      when ins == 27 or ins == 28 {
        wn = 5  do want
        at = 1  do sreg  do set_k
        at = 2  do sreg  do set_i
        at = 3  do sreg  do set_j
        when ins == 27 { text SAT "sa_listen" } else { text SAT "sa_reach" }
        do call_t
        at = 4  fv = 1  do jump_f
      }
      when ins == 29 or ins == 30 {
        wn = 5  do want
        at = 1  do sreg  do set_i
        at = 2  do sreg  do set_j
        at = 3  do sreg  do set_k
        when ins == 29 { text SAT "sa_pass" } else { text SAT "sa_hear" }
        do call_t
        at = 4  fv = 1  do jump_f
      }
      when ins == 32 {
        wn = 3  do want
        at = 1  do sreg  do set_j
        at = 2  do sreg  do set_i
        text SAT "sa_sayb"  do call_t
      }
      when ins == 31 {
        wn = 2  do want
        at = 1  do sreg  do set_i  text SAT "sa_part"  do call_t
      }
      when ins == 18 or ins == 19 {
        wn = 3  do want
        at = 2  do sreg  mr = 2  do m_r
        at = 1  do sreg
        when ins == 18 { mr = 6  do m_r  text SAT "CALL M_load"  do a_line } else { mr = 7  do m_r  text SAT "CALL M_store"  do a_line }
      }
      when ins == 23 {
        wn = 2  do want
        text SAT "CALL "  do a_t  at = 1  do a_label  do a_nl
      }
      when ins == 24 {
        wn = 1  do want
        text SAT "RET"  do a_line
      }
      when ins == 14 {
        wn = 1  do want
        text SAT "SET r7 0"  do a_line  text SAT "SET r0 231"  do a_line  text SAT "SYS"  do a_line
      }
    }
  }
}

act sa_use {  ; SAS with each `USE "file"` line replaced by that file's lines (from the program's own place), each once
  local q ls le k st ln plen dl n0 changed
  ; the program's place: its path up to the last /
  dl = 0
  walk j from 0 to #SAO { when SAO[j] == 47 { dl = j + 1 } }
  make SUSED 4096
  nus = 0
  walk round from 0 to 16 {
    changed = 0
    make SNEW 0
    nn = 0
    make SNEW #SAS + 1
    ls = 0
    walk q from 0 to #SAS + 1 {
      when q == #SAS or SAS[q] == 10 {
        le = q
        k = ls
        walk { close when k >= le  close when SAS[k] != 32 and SAS[k] != 9  k += 1 }
        isuse = 0
        when k + 5 < le and SAS[k] == 85 and SAS[k + 1] == 83 and SAS[k + 2] == 69 and SAS[k + 3] == 32 { isuse = 1 }
        when isuse == 1 {
          st = k + 4
          walk { close when st >= le  close when SAS[st] == 34  st += 1 }
          ln = 0
          walk { close when st + 1 + ln >= le  close when SAS[st + 1 + ln] == 34  ln += 1 }
          ; the path: the program's place, then the name
          make SUP dl + ln + 1
          walk j from 0 to dl { SUP[j] = SAO[j] }
          walk j from 0 to ln { SUP[dl + j] = SAS[st + 1 + j] }
          SUP[dl + ln] = 0
          ; taken already?
          seen = 0
          o = 0
          walk {
            close when o >= nus
            plen = 0
            walk { close when SUSED[o + plen] == 0  plen += 1 }
            when plen == dl + ln {
              same = 1
              walk j from 0 to plen { when SUSED[o + j] != SUP[j] { same = 0  close } }
              when same == 1 { seen = 1 }
            }
            o += plen + 1
          }
          when seen == 0 {
            walk j from 0 to dl + ln + 1 { SUSED[nus + j] = SUP[j] }
            nus += dl + ln + 1
            take SUF from path SUP
            make SGROW nn + #SUF + 1 + #SAS
            walk j from 0 to nn { SGROW[j] = SNEW[j] }
            swap SNEW SGROW
            walk j from 0 to #SUF { SNEW[nn + j] = SUF[j] }
            nn += #SUF
            SNEW[nn] = 10
            nn += 1
          }
          changed = 1
        } else {
          when nn + (le - ls) + 1 > #SNEW {
            make SGROW 2 * #SNEW + (le - ls) + 2
            walk j from 0 to nn { SGROW[j] = SNEW[j] }
            swap SNEW SGROW
          }
          walk j from ls to le { SNEW[nn + j - ls] = SAS[j] }
          nn += le - ls
          when q < #SAS { SNEW[nn] = 10  nn += 1 }
        }
        ls = q + 1
      }
    }
    make SAS nn
    walk j from 0 to nn { SAS[j] = SNEW[j] }
    close when changed == 0
  }
}

; ---- the program ----
do base_start
name SAH from arg 1
name SAT from arg 2
make SAO #SAT + 1
walk j from 0 to #SAT { SAO[j] = SAT[j] }
SAO[#SAT] = 0
take SAS from path SAO
do sa_use
name SAT from arg 3
make SAO #SAT + 1
walk j from 0 to #SAT { SAO[j] = SAT[j] }
SAO[#SAT] = 0
make ASB 64 * #SAS + 4096
make SKO 256
make SKL 256
make SAD #SAS + 1
make SDO #SAS + 1
make SDL #SAS + 1
nas = 0
nsd = 0
nsdt = 0
; the start: the runtime ready
text SAT "STORE8 - - 1 V__sp r4"  do a_line
text SAT "CALL A_sa_start"  do a_line
sline = 1
ls0 = 0
walk q0 from 0 to #SAS + 1 {
  when q0 == #SAS or SAS[q0] == 10 {
    le0 = q0
    do sa_line
    sline += 1
    ls0 = q0 + 1
  }
}
; past the last line: the end
text SAT "SET r7 0"  do a_line  text SAT "SET r0 231"  do a_line  text SAT "SYS"  do a_line
; the texts SAYT writes
walk t from 0 to nsdt {
  text SAT "TEXT St"  do a_t  an = t  do a_n
  text SAT " \""  do a_t
  walk j from 0 to SDL[t] {
    c = SAD[SDO[t] + j]
    ASB[nas] = 92  ASB[nas + 1] = 120
    d = c >> 4
    when d < 10 { ASB[nas + 2] = 48 + d } else { ASB[nas + 2] = 87 + d }
    d = c & 15
    when d < 10 { ASB[nas + 3] = 48 + d } else { ASB[nas + 3] = 87 + d }
    nas += 4
  }
  text SAT "\""  do a_line
}

; ---- the runtime, compiled by B ----
make ARGP #SAH + 7
walk j from 0 to #SAH { ARGP[j] = SAH[j] }
text SAT "/sart.b"
walk j from 0 to 7 { ARGP[#SAH + j] = SAT[j] }
use "cc/main.b"

; ---- both, assembled ----
make SAP #SAH + 8
walk j from 0 to #SAH { SAP[j] = SAH[j] }
text SAT "/sam.s"
walk j from 0 to 6 { SAP[#SAH + j] = SAT[j] }
SAP[#SAH + 6] = 0
take SAM from path SAP
make ASRC nas + #SAM + 1 + nout
walk j from 0 to nas { ASRC[j] = ASB[j] }
walk j from 0 to #SAM { ASRC[nas + j] = SAM[j] }
ASRC[nas + #SAM] = 10
walk j from 0 to nout { ASRC[nas + #SAM + 1 + j] = OUTB[j] }
; PROGRAM.s: the assembly itself
when #SAO >= 3 and SAO[#SAO - 3] == 46 and SAO[#SAO - 2] == 115 {
  give ASRC #ASRC to path SAO
  end 0
}
use "as/run.b"
give ELF elfn to path SAO runnable
