; cb/gen: the parsed program (cb/parse.b) into the B assembly. Every value is held in r0 the way C means it: a signed
; type sign-extended to 64 bits, an unsigned one zero-extended, so each operation, narrowed back to its type, is C's.
; What is waiting is on the stack; no register is kept across a call, so the B library's acts may use them all.
;
; A C function is shaped as a B act: its arguments in the whole CA (the B library's), copied into its frame (below r5)
; as it begins; its value in r0 and in cret. A function no file defines is the B library's act c_NAME; a global no file
; defines is the library's cNAME. Labels: Cf (functions), Cg (globals), Cs (strings), Cl (places in code).
;
;   gen_all     -> ASM[0 .. nasm): the start, every function, the globals, the strings
use "parse.b"
use "big.b"
use "float.b"

whole ASM u8        ; the assembly written
whole ETX u8        ; a piece of it
whole STRS u32      ; strings met: their node, in order
whole LBRK u32      ; the places a break and a continue go to, innermost last
whole LCON u32

; ---- writing ----
act a_t {  ; ETX appended
  shares nasm
  walk j from 0 to #ETX { ASM[nasm + j] = ETX[j] }
  nasm += #ETX
}
act a_n {  ; en, in decimal (0 .. 2^64 - 1)
  shares en nasm
  v = en
  nd = 0
  make ETX 24
  walk { ETX[nd] = 48 + v % 10  nd += 1  v = v / 10  close when v == 0 }
  walk j from 0 to nd { ASM[nasm + j] = ETX[nd - 1 - j] }
  nasm += nd
}
act a_nl {
  shares nasm
  ASM[nasm] = 10
  nasm += 1
}
act a_line {  ; ETX and the line's end
  shares nasm
  do a_t
  do a_nl
}
act a_tok {  ; token ta's text
  shares nasm ta
  walk j from 0 to TKL[ta] { ASM[nasm + j] = SRCT[TKO[ta] + j] }
  nasm += TKL[ta]
}
act a_lab {  ; "Cl" and label en
  shares en nasm
  ASM[nasm] = 67  ASM[nasm + 1] = 108
  nasm += 2
  do a_n
}
act a_ins_n {  ; ETX, then en, then the line's end ("SUBI r0 " 16)
  shares en nasm
  do a_t
  do a_n
  do a_nl
}
act a_jump {  ; ETX (a jump), then label en
  shares en nasm
  do a_t
  do a_lab
  do a_nl
}
act a_def {  ; label en defined here
  shares en nasm
  do a_lab
  ASM[nasm] = 58
  nasm += 1
  do a_nl
}
act new_label {  ; en: a new label
  shares en nlab
  en = nlab
  nlab += 1
}
act fail_here {  ; what cb cannot yet build: said, and where
  shares pp
  say "cb: cannot build this yet: ", raw ETX #ETX, "\n"
  end 1
}

; ---- the function and global labels ----
act a_fname {  ; function gf's label
  shares en gf nasm ta
  when FNB[gf] == 0 {
    text ETX "A_c_"  do a_t
    ta = FNTK[gf]  do a_tok
  } else {
    text ETX "Cf"  do a_t
    en = gf  do a_n
    ASM[nasm] = 95
    nasm += 1
    ta = FNTK[gf]  do a_tok
  }
}
act a_gname {  ; global gg's label (the library's cNAME if no file defines it)
  shares en gg nasm ta
  when GVD[gg] == 0 {
    text ETX "V_c"  do a_t
    ta = GVTK[gg]  do a_tok
  } else {
    text ETX "Cg"  do a_t
    en = gg  do a_n
    ASM[nasm] = 95
    nasm += 1
    ta = GVTK[gg]  do a_tok
  }
}

; ---- types ----
act is_signed {  ; ys: type ty is a signed integer
  shares ty ys
  ys = 0
  when TYK[ty] == 2 or TYK[ty] == 3 or TYK[ty] == 5 or TYK[ty] == 7 or TYK[ty] == 9 { ys = 1 }
}
act narrow {  ; r0 as type ty holds it: sign- or zero-extended from its size
  shares en nasm ty ys
  k = TYK[ty]
  when k >= 2 and k <= 8 {
    sh = 64 - 8 * TYS[ty]
    do is_signed
    text ETX "SHLI r0 "  en = sh  do a_ins_n
    when ys == 1 { text ETX "SARI r0 " } else { text ETX "SHRI r0 " }
    en = sh  do a_ins_n
  }
}
act ld_ty {  ; r0: the value of type ty at the address in r0 (an array, struct or function: the address itself)
  shares en nasm ty ys
  k = TYK[ty]
  when k >= 2 and k <= 12 {
    s = TYS[ty]
    when s == 1 { text ETX "LOAD1 r0 r0 - 1 0" } else when s == 2 { text ETX "LOAD2 r0 r0 - 1 0" }
    else when s == 4 { text ETX "LOAD4 r0 r0 - 1 0" } else { text ETX "LOAD8 r0 r0 - 1 0" }
    do a_line
    do is_signed
    when ys == 1 and s < 8 { do narrow }
  }
}
act st_ty {  ; the value in r0 (of type ty) to the address in r1; a struct: copied from the address in r0
  shares en nasm nlab ty
  local l0 l1
  k = TYK[ty]
  when k == 14 {
    text ETX "PUSH r1"  do a_line
    text ETX "SET r2 "  en = TYS[ty]  do a_ins_n
    do new_label  l0 = en
    do new_label  l1 = en
    en = l0  do a_def
    text ETX "CMPI r2 0"  do a_line
    text ETX "JE "  en = l1  do a_jump
    text ETX "LOAD1 r3 r0 - 1 0"  do a_line
    text ETX "STORE1 r1 - 1 0 r3"  do a_line
    text ETX "ADDI r0 1"  do a_line
    text ETX "ADDI r1 1"  do a_line
    text ETX "SUBI r2 1"  do a_line
    text ETX "JMP "  en = l0  do a_jump
    en = l1  do a_def
    text ETX "POP r0"  do a_line
  } else {
    s = TYS[ty]
    when s == 1 { text ETX "STORE1 r1 - 1 0 r0" } else when s == 2 { text ETX "STORE2 r1 - 1 0 r0" }
    else when s == 4 { text ETX "STORE4 r1 - 1 0 r0" } else { text ETX "STORE8 r1 - 1 0 r0" }
    do a_line
  }
}
act lib1 {  ; r0 := the library act ETX done with r0 as its one argument (doubles: c_dadd and the like)
  shares nasm
  make TF #ETX
  walk j from 0 to #ETX { TF[j] = ETX[j] }
  text ETX "LOAD8 r11 - - 1 V_B_CA"  do a_line
  text ETX "STORE8 r11 - 1 0 r0"  do a_line
  text ETX "CALL "  do a_t
  make ETX #TF
  walk j from 0 to #TF { ETX[j] = TF[j] }
  do a_line
  text ETX "LOAD8 r0 - - 1 V_cret"  do a_line
}
act lib2 {  ; r0 := the library act ETX done with r0, r1
  shares nasm
  make TF #ETX
  walk j from 0 to #ETX { TF[j] = ETX[j] }
  text ETX "LOAD8 r11 - - 1 V_B_CA"  do a_line
  text ETX "STORE8 r11 - 1 0 r0"  do a_line
  text ETX "STORE8 r11 - 1 8 r1"  do a_line
  text ETX "CALL "  do a_t
  make ETX #TF
  walk j from 0 to #TF { ETX[j] = TF[j] }
  do a_line
  text ETX "LOAD8 r0 - - 1 V_cret"  do a_line
}
act conv {  ; r0, of type cfrom, as type cto
  shares cfrom cto en nasm ty ys
  local kf kt
  kf = TYK[cfrom]
  kt = TYK[cto]
  when kt == 11 and kf != 11 and kf >= 2 and kf <= 12 {
    ty = cfrom  do is_signed
    when ys == 1 { text ETX "A_c_i2d" } else { text ETX "A_c_u2d" }
    do lib1
  } else when kt != 11 and kf == 11 and kt >= 2 and kt <= 12 {
    ty = cto  do is_signed
    when ys == 1 or TYS[cto] < 8 { text ETX "A_c_d2i" } else { text ETX "A_c_d2u" }
    do lib1
    ty = cto  do narrow
  } else when kt >= 2 and kt <= 10 and TYS[cto] < 8 {
    ty = cto  do narrow
  }
}

; ---- addresses ----
act g_addr {  ; r0: the address of the lvalue ge
  shares cfrom cto en gd gf gg ge nasm nlab nty rt tb ty ys
  local e k
  e = ge
  k = EK[e]
  when k == 3 {
    when E1[e] == 2 { text ETX "COPY r0 r5"  do a_line  text ETX "SUBI r0 "  en = E2[e]  do a_ins_n }
    else when E1[e] == 1 { text ETX "SET r0 "  do a_t  gg = E2[e]  do a_gname  do a_nl }
    else { text ETX "SET r0 "  do a_t  gf = E2[e]  do a_fname  do a_nl }
  } else when k == 16 {
    ge = E1[e]  do g_expr
  } else when k == 7 {
    ; a[i]: whichever is the pointer, plus the other times the size of what it points to
    ty = ET[E1[e]]  do decay
    when TYK[ty] == 12 {
      ge = E1[e]  do g_expr
      text ETX "PUSH r0"  do a_line
      ge = E2[e]  do g_expr
    } else {
      ge = E2[e]  do g_expr
      text ETX "PUSH r0"  do a_line
      ge = E1[e]  do g_expr
    }
    text ETX "SET r1 "  en = TYS[ET[e]]  do a_ins_n
    text ETX "MUL r0 r1"  do a_line
    text ETX "COPY r1 r0"  do a_line
    text ETX "POP r0"  do a_line
    text ETX "ADD r0 r1"  do a_line
  } else when k == 5 {
    ge = E1[e]  do g_addr
    text ETX "ADDI r0 "  en = FDO[E2[e]]  do a_ins_n
  } else when k == 6 {
    ge = E1[e]  do g_expr
    text ETX "ADDI r0 "  en = FDO[E2[e]]  do a_ins_n
  } else when k == 2 {
    do str_label
  } else when k == 4 {
    ; a call's struct value: not in the kernel
    text ETX "a struct returned by value"  do fail_here
  } else {
    text ETX "an address of this kind of expression"  do fail_here
  }
}
act str_label {  ; r0: the address of string node ge
  shares en ge nasm nstr
  text ETX "SET r0 Cs"  do a_t
  STRS[nstr] = ge
  en = nstr  do a_n  do a_nl
  nstr += 1
}

; ---- values ----
act g_test {  ; r0: 1 if expression ge is true, 0 if not
  shares cfrom cto en gd gf gg ge nasm nlab nty rt tb ty ys
  local e t
  e = ge
  do g_expr
  ty = ET[e]  do decay  t = ty
  when TYK[t] == 11 {
    text ETX "A_c_dnz"  do lib1
  } else {
    do new_label
    text ETX "CMPI r0 0"  do a_line
    text ETX "SET r0 0"  do a_line
    text ETX "JE "  do a_jump
    text ETX "SET r0 1"  do a_line
    do a_def
  }
}

act g_op {  ; r0 := r0 op r1, both of type gct (op the punctuator class gop); narrowed to gct
  shares en gct gop nasm ty ys
  local o
  o = gop
  ty = gct
  when TYK[gct] == 11 {
    when o == 114 { text ETX "A_c_dadd" } else when o == 115 { text ETX "A_c_dsub" }
    else when o == 113 { text ETX "A_c_dmul" } else { text ETX "A_c_ddiv" }
    do lib2
  } else {
    do is_signed
    when o == 114 { text ETX "ADD r0 r1"  do a_line }
    else when o == 115 { text ETX "SUB r0 r1"  do a_line }
    else when o == 113 { text ETX "MUL r0 r1"  do a_line }
    else when o == 112 { text ETX "AND r0 r1"  do a_line }
    else when o == 129 { text ETX "OR r0 r1"  do a_line }
    else when o == 128 { text ETX "XOR r0 r1"  do a_line }
    else when o == 120 { text ETX "SHL r0"  do a_line }
    else when o == 121 { when ys == 1 { text ETX "SAR r0" } else { text ETX "SHR r0" }  do a_line }
    else when o == 118 or o == 119 {
      when ys == 1 { text ETX "CALL Csdiv"  do a_line } else { text ETX "SET r2 0"  do a_line  text ETX "DIVREM r1"  do a_line }
      when o == 119 { text ETX "COPY r0 r2"  do a_line }
    }
    ty = gct  do narrow
  }
}

act g_binary {  ; binary node ge
  shares cfrom cto en gct gd ge gf gg gop nasm nlab nty rt tb ty ua kub ys
  local e o ta0 tb0 ct l0 l1 sz
  e = ge
  o = E3[e]
  ty = ET[E1[e]]  do decay  ta0 = ty
  ty = ET[E2[e]]  do decay  tb0 = ty
  when o == 130 or o == 131 {
    ; && and ||: the right only if the left does not decide
    do new_label  l0 = en
    do new_label  l1 = en
    ge = E1[e]  do g_test
    text ETX "CMPI r0 0"  do a_line
    when o == 130 { text ETX "JE " } else { text ETX "JNE " }
    en = l0  do a_jump
    ge = E2[e]  do g_test
    text ETX "JMP "  en = l1  do a_jump
    en = l0  do a_def
    when o == 130 { text ETX "SET r0 0" } else { text ETX "SET r0 1" }
    do a_line
    en = l1  do a_def
  } else when o >= 122 and o <= 127 {
    ; comparisons: of pointers, unsigned; else at the type both are taken to
    when TYK[ta0] == 12 or TYK[tb0] == 12 { ct = 10 } else { ua = ta0  kub = tb0  do usual  ct = ty }
    ge = E1[e]  do g_expr  cfrom = ta0  cto = ct  do conv
    text ETX "PUSH r0"  do a_line
    ge = E2[e]  do g_expr  cfrom = tb0  cto = ct  do conv
    text ETX "COPY r1 r0"  do a_line
    text ETX "POP r0"  do a_line
    when TYK[ct] == 11 {
      ; c_dcmp: 0 less, 1 equal, 2 greater, 3 unordered
      text ETX "A_c_dcmp"  do lib2
      text ETX "COPY r1 r0"  do a_line
      when o == 126 { text ETX "CMPI r1 1"  do a_line  text ETX "SET r0 1"  do a_line  do new_label  text ETX "JE "  do a_jump  text ETX "SET r0 0"  do a_line  do a_def }
      else when o == 127 { text ETX "CMPI r1 1"  do a_line  text ETX "SET r0 1"  do a_line  do new_label  text ETX "JNE "  do a_jump  text ETX "SET r0 0"  do a_line  do a_def }
      else when o == 122 { text ETX "CMPI r1 0"  do a_line  text ETX "SET r0 1"  do a_line  do new_label  text ETX "JE "  do a_jump  text ETX "SET r0 0"  do a_line  do a_def }
      else when o == 123 { text ETX "CMPI r1 2"  do a_line  text ETX "SET r0 1"  do a_line  do new_label  text ETX "JE "  do a_jump  text ETX "SET r0 0"  do a_line  do a_def }
      else when o == 124 { text ETX "CMPI r1 1"  do a_line  text ETX "SET r0 1"  do a_line  do new_label  text ETX "JBE "  do a_jump  text ETX "SET r0 0"  do a_line  do a_def }
      else {
        ; >=: equal or greater
        do new_label  l0 = en
        text ETX "SET r0 1"  do a_line
        text ETX "CMPI r1 1"  do a_line  text ETX "JE "  en = l0  do a_jump
        text ETX "CMPI r1 2"  do a_line  text ETX "JE "  en = l0  do a_jump
        text ETX "SET r0 0"  do a_line
        en = l0  do a_def
      }
    } else {
      ty = ct  do is_signed
      text ETX "CMP r0 r1"  do a_line
      text ETX "SET r0 1"  do a_line
      do new_label
      when o == 126 { text ETX "JE " } else when o == 127 { text ETX "JNE " }
      else when ys == 1 and o == 122 { text ETX "JL " } else when ys == 1 and o == 123 { text ETX "JG " }
      else when ys == 1 and o == 124 { text ETX "JLE " } else when ys == 1 and o == 125 { text ETX "JGE " }
      else when o == 122 { text ETX "JB " } else when o == 123 { text ETX "JA " }
      else when o == 124 { text ETX "JBE " } else { text ETX "JAE " }
      do a_jump
      text ETX "SET r0 0"  do a_line
      do a_def
    }
  } else when (o == 114 or o == 115) and (TYK[ta0] == 12 or TYK[tb0] == 12) {
    ; pointer arithmetic
    when TYK[ta0] == 12 and TYK[tb0] == 12 {
      ; the distance, in what they point to
      ge = E1[e]  do g_expr
      text ETX "PUSH r0"  do a_line
      ge = E2[e]  do g_expr
      text ETX "COPY r1 r0"  do a_line
      text ETX "POP r0"  do a_line
      text ETX "SUB r0 r1"  do a_line
      sz = TYS[TYB[ta0]]
      when sz > 1 {
        text ETX "SET r1 "  en = sz  do a_ins_n
        text ETX "CALL Csdiv"  do a_line
      }
    } else {
      when TYK[ta0] == 12 {
        ge = E1[e]  do g_expr
        text ETX "PUSH r0"  do a_line
        ge = E2[e]  do g_expr
        sz = TYS[TYB[ta0]]
      } else {
        ge = E2[e]  do g_expr
        text ETX "PUSH r0"  do a_line
        ge = E1[e]  do g_expr
        sz = TYS[TYB[tb0]]
      }
      text ETX "SET r1 "  en = sz  do a_ins_n
      text ETX "MUL r0 r1"  do a_line
      text ETX "COPY r1 r0"  do a_line
      text ETX "POP r0"  do a_line
      when o == 114 { text ETX "ADD r0 r1" } else { text ETX "SUB r0 r1" }
      do a_line
    }
  } else {
    ct = ET[e]
    ge = E1[e]  do g_expr  cfrom = ta0  cto = ct  do conv
    text ETX "PUSH r0"  do a_line
    ge = E2[e]  do g_expr
    when o != 120 and o != 121 { cfrom = tb0  cto = ct  do conv }
    text ETX "COPY r1 r0"  do a_line
    text ETX "POP r0"  do a_line
    gop = o  gct = ct  do g_op
  }
}

act g_call {  ; call node ge: its arguments into CA, the function done, its value in r0
  shares cfrom cto en gd gf gg ge nasm nlab nty rt tb ty ys
  local e c n ft np p0 i t fi tot sz off
  e = ge
  c = E1[e]
  when EK[c] != 3 or E1[c] != 3 { text ETX "a call through a pointer"  do fail_here }
  fi = E2[c]
  ft = FNTY[fi]
  np = TYP[ft]
  n = E3[e]
  when TYK[TYB[ft]] == 14 { text ETX "a function returning a struct"  do fail_here }
  ; each argument a slot of 8 bytes in CA; a struct, its bytes, in as many slots as they need
  tot = 0
  walk j from 0 to n {
    i = LS[E2[e] + j]
    ty = ET[i]  do decay  t = ty
    ge = i  do g_expr
    when j < np and TYK[t] != 14 { cfrom = t  cto = PAR[TYN[ft] + j]  do conv }
    text ETX "PUSH r0"  do a_line
    sz = 8
    when TYK[t] == 14 { sz = (TYS[t] + 7) / 8 * 8 }
    tot += sz
  }
  text ETX "LOAD8 r11 - - 1 V_B_CA"  do a_line
  off = tot
  walk j from 0 to n {
    i = LS[E2[e] + n - 1 - j]
    ty = ET[i]  do decay  t = ty
    text ETX "POP r0"  do a_line
    when TYK[t] == 14 {
      off -= (TYS[t] + 7) / 8 * 8
      text ETX "COPY r1 r11"  do a_line
      text ETX "ADDI r1 "  en = off  do a_ins_n
      ty = t  do st_ty
    } else {
      off -= 8
      text ETX "STORE8 r11 - 1 "  do a_t  en = off  do a_n  text ETX " r0"  do a_line
    }
  }
  text ETX "SET r0 "  en = n  do a_ins_n
  text ETX "STORE8 - - 1 V_cnarg r0"  do a_line
  text ETX "CALL "  do a_t  gf = fi  do a_fname  do a_nl
  text ETX "LOAD8 r0 - - 1 V_cret"  do a_line
  ty = TYB[ft]  do narrow
}

act g_expr {  ; r0: the value of expression ge
  shares cfrom cto dres en gct gd ge gf gg gop nasm nlab nty rt tb ty ys
  local e k t l0 l1 a d
  e = ge
  k = EK[e]
  when k == 1 {
    text ETX "SET r0 "  en = EX[e]  do a_ins_n
  } else when k == 19 {
    gd = e  do dconst
    text ETX "SET r0 "  en = dres  do a_ins_n
  } else when k == 2 {
    do str_label
  } else when k == 3 or k == 5 or k == 6 or k == 7 or k == 16 {
    do g_addr
    ty = ET[e]  do ld_ty
  } else when k == 15 {
    ge = E1[e]  do g_addr
  } else when k == 4 {
    do g_call
  } else when k == 8 {
    ge = E1[e]  do g_expr
    ty = ET[E1[e]]  do decay
    when E2[e] == 3 {
      ; !: 1 where it is 0
      t = ty
      when TYK[t] == 11 { text ETX "A_c_dnz"  do lib1 }
      do new_label
      text ETX "CMPI r0 0"  do a_line
      text ETX "SET r0 1"  do a_line
      text ETX "JE "  do a_jump
      text ETX "SET r0 0"  do a_line
      do a_def
    } else {
      cfrom = ty  cto = ET[e]  do conv
      when TYK[ET[e]] == 11 {
        when E2[e] == 1 { text ETX "SET r1 9223372036854775808"  do a_line  text ETX "XOR r0 r1"  do a_line }
      } else {
        when E2[e] == 1 { text ETX "COPY r1 r0"  do a_line  text ETX "SET r0 0"  do a_line  text ETX "SUB r0 r1"  do a_line }
        when E2[e] == 2 { text ETX "SET r1 18446744073709551615"  do a_line  text ETX "XOR r0 r1"  do a_line }
        ty = ET[e]  do narrow
      }
    }
  } else when k == 9 {
    do g_binary
  } else when k == 10 {
    do g_assign
  } else when k == 11 {
    do new_label  l0 = en
    do new_label  l1 = en
    ge = E1[e]  do g_test
    text ETX "CMPI r0 0"  do a_line
    text ETX "JE "  en = l0  do a_jump
    ge = E2[e]  do g_expr
    ty = ET[E2[e]]  do decay
    when TYK[ET[e]] != 1 { cfrom = ty  cto = ET[e]  do conv }
    text ETX "JMP "  en = l1  do a_jump
    en = l0  do a_def
    ge = E3[e]  do g_expr
    ty = ET[E3[e]]  do decay
    when TYK[ET[e]] != 1 { cfrom = ty  cto = ET[e]  do conv }
    en = l1  do a_def
  } else when k == 12 {
    ge = E1[e]  do g_expr
    ge = E2[e]  do g_expr
  } else when k == 13 {
    ge = E1[e]  do g_expr
    ty = ET[E1[e]]  do decay
    when TYK[ET[e]] != 1 { cfrom = ty  cto = ET[e]  do conv }
  } else when k == 17 or k == 18 {
    ; ++ and --, before or after: by 1, or by the size of what a pointer points to
    t = ET[e]
    when TYK[t] == 11 { text ETX "++ or -- on a double"  do fail_here }
    d = 1
    when TYK[t] == 12 { d = TYS[TYB[t]] }
    ge = E1[e]  do g_addr
    text ETX "PUSH r0"  do a_line
    ty = t  do ld_ty
    when k == 18 { text ETX "PUSH r0"  do a_line }
    when E2[e] == 1 { text ETX "ADDI r0 " } else { text ETX "SUBI r0 " }
    en = d  do a_ins_n
    ty = t  do narrow
    when k == 18 {
      text ETX "LOAD8 r1 r4 - 1 8"  do a_line
      ty = t  do st_ty
      text ETX "POP r0"  do a_line
      text ETX "POP r1"  do a_line
    } else {
      text ETX "POP r1"  do a_line
      ty = t  do st_ty
    }
  } else {
    text ETX "an expression of this kind"  do fail_here
  }
}

act g_assign {  ; assignment node ge: = or op=
  shares cfrom cto en gct gd ge gf gg gop nasm nlab nty rt tb ty ua kub ys
  local e o lt rt0 ct sz
  e = ge
  o = E3[e]
  lt = ET[E1[e]]
  ty = ET[E2[e]]  do decay  rt0 = ty
  when o == 0 and TYK[lt] == 14 {
    ge = E2[e]  do g_expr
    text ETX "PUSH r0"  do a_line
    ge = E1[e]  do g_addr
    text ETX "COPY r1 r0"  do a_line
    text ETX "POP r0"  do a_line
    ty = lt  do st_ty
  } else when o == 0 {
    ge = E1[e]  do g_addr
    text ETX "PUSH r0"  do a_line
    ge = E2[e]  do g_expr
    cfrom = rt0  cto = lt  do conv
    text ETX "POP r1"  do a_line
    ty = lt  do st_ty
  } else {
    ge = E1[e]  do g_addr
    text ETX "PUSH r0"  do a_line
    ty = lt  do ld_ty
    when TYK[lt] == 12 {
      ; p += n, p -= n: in what p points to
      text ETX "PUSH r0"  do a_line
      ge = E2[e]  do g_expr
      text ETX "SET r1 "  en = TYS[TYB[lt]]  do a_ins_n
      text ETX "MUL r0 r1"  do a_line
      text ETX "COPY r1 r0"  do a_line
      text ETX "POP r0"  do a_line
      when o == 114 { text ETX "ADD r0 r1" } else { text ETX "SUB r0 r1" }
      do a_line
    } else {
      when o == 120 or o == 121 { ty = lt  do promote  ct = ty } else { ua = lt  kub = rt0  do usual  ct = ty }
      cfrom = lt  cto = ct  do conv
      text ETX "PUSH r0"  do a_line
      ge = E2[e]  do g_expr
      when o != 120 and o != 121 { cfrom = rt0  cto = ct  do conv }
      text ETX "COPY r1 r0"  do a_line
      text ETX "POP r0"  do a_line
      gop = o  gct = ct  do g_op
      cfrom = ct  cto = lt  do conv
    }
    text ETX "POP r1"  do a_line
    ty = lt  do st_ty
  }
}

; ---- initializers ----
act zero_at {  ; the gzn bytes at the address on the stack's top, zero
  shares en gzn nasm nlab
  local l0 l1
  do new_label  l0 = en
  do new_label  l1 = en
  text ETX "LOAD8 r1 r4 - 1 0"  do a_line
  text ETX "SET r2 "  en = gzn  do a_ins_n
  text ETX "SET r0 0"  do a_line
  en = l0  do a_def
  text ETX "CMPI r2 0"  do a_line
  text ETX "JE "  en = l1  do a_jump
  text ETX "STORE1 r1 - 1 0 r0"  do a_line
  text ETX "ADDI r1 1"  do a_line
  text ETX "SUBI r2 1"  do a_line
  text ETX "JMP "  en = l0  do a_jump
  en = l1  do a_def
}
act init_at {  ; initializer gi of type gity, at the stack top's address plus gio (already zero)
  shares cfrom cto en gd gf gg ge gi gio gity nasm nlab nty rt tb ty ys
  local i t o el l0 l1
  i = gi
  t = gity
  o = gio
  when EK[i] == 41 {
    when TYK[t] == 13 {
      el = TYB[t]
      walk j from 0 to E2[i] {
        gi = LS[E1[i] + j]  gity = el  gio = o + j * TYS[el]  do init_at
      }
    } else when TYK[t] == 14 {
      walk j from 0 to E2[i] {
        gi = LS[E1[i] + j]  gity = FDT[SFF[TYN[t]] + j]  gio = o + FDO[SFF[TYN[t]] + j]  do init_at
      }
    } else {
      ; { x } for a scalar
      gi = LS[E1[i]]  gity = t  gio = o  do init_at
    }
  } else when EK[i] == 2 and TYK[t] == 13 {
    ; the string's bytes, to its 0 or the array's end (what follows is already zero)
    do new_label  l0 = en
    do new_label  l1 = en
    ge = i  do g_expr
    text ETX "LOAD8 r1 r4 - 1 0"  do a_line
    text ETX "ADDI r1 "  en = o  do a_ins_n
    text ETX "SET r2 "  en = TYS[t]  do a_ins_n
    en = l0  do a_def
    text ETX "CMPI r2 0"  do a_line
    text ETX "JE "  en = l1  do a_jump
    text ETX "LOAD1 r3 r0 - 1 0"  do a_line
    text ETX "STORE1 r1 - 1 0 r3"  do a_line
    text ETX "CMPI r3 0"  do a_line
    text ETX "JE "  en = l1  do a_jump
    text ETX "ADDI r0 1"  do a_line
    text ETX "ADDI r1 1"  do a_line
    text ETX "SUBI r2 1"  do a_line
    text ETX "JMP "  en = l0  do a_jump
    en = l1  do a_def
  } else {
    ge = i  do g_expr
    ty = ET[i]  do decay
    cfrom = ty  cto = t  do conv
    text ETX "LOAD8 r1 r4 - 1 0"  do a_line
    text ETX "ADDI r1 "  en = o  do a_ins_n
    ty = t  do st_ty
  }
}

; ---- statements ----
act g_stmt {  ; statement gs
  shares cfrom cto en gd gf gfn gg ge gi gio gity gstm gzn nasm nlab nloop nty rt tb ty ys
  local s k l0 l1 l2
  s = gstm
  k = EK[s]
  when k == 30 {
    walk j from 0 to E2[s] { gstm = LS[E1[s] + j]  do g_stmt }
  } else when k == 31 {
    ge = E1[s]  do g_expr
  } else when k == 32 {
    do new_label  l0 = en
    do new_label  l1 = en
    ge = E1[s]  do g_test
    text ETX "CMPI r0 0"  do a_line
    text ETX "JE "  en = l0  do a_jump
    gstm = E2[s]  do g_stmt
    text ETX "JMP "  en = l1  do a_jump
    en = l0  do a_def
    when E3[s] != 0 { gstm = E3[s]  do g_stmt }
    en = l1  do a_def
  } else when k == 33 or k == 34 or k == 35 {
    do new_label  l0 = en
    do new_label  l1 = en
    do new_label  l2 = en
    ; l0: the top, l1: continue, l2: break
    LBRK[nloop] = l2  LCON[nloop] = l1
    nloop += 1
    when k == 34 and E1[s] != 0 { gstm = E1[s]  do g_stmt }
    en = l0  do a_def
    when k == 33 or (k == 34 and E2[s] != 0) {
      ge = E2[s]
      when k == 33 { ge = E1[s] }
      do g_test
      text ETX "CMPI r0 0"  do a_line
      text ETX "JE "  en = l2  do a_jump
    }
    when k == 33 { gstm = E2[s] } else when k == 34 { gstm = E4[s] } else { gstm = E1[s] }
    do g_stmt
    en = l1  do a_def
    when k == 34 and E3[s] != 0 { ge = E3[s]  do g_expr }
    when k == 35 {
      ge = E2[s]  do g_test
      text ETX "CMPI r0 0"  do a_line
      text ETX "JNE "  en = l0  do a_jump
    } else {
      text ETX "JMP "  en = l0  do a_jump
    }
    en = l2  do a_def
    nloop -= 1
  } else when k == 36 {
    when E1[s] != 0 {
      ge = E1[s]  do g_expr
      ty = ET[E1[s]]  do decay
      cfrom = ty  cto = TYB[FNTY[gfn]]  do conv
    }
    text ETX "JMP Cr"  do a_t  en = gfn  do a_n  do a_nl
  } else when k == 37 {
    text ETX "JMP "  en = LBRK[nloop - 1]  do a_jump
  } else when k == 38 {
    text ETX "JMP "  en = LCON[nloop - 1]  do a_jump
  } else when k == 39 {
    when E2[s] != 0 {
      ; the local's place, zero, then what its initializer says
      text ETX "COPY r0 r5"  do a_line
      text ETX "SUBI r0 "  en = E1[s]  do a_ins_n
      text ETX "PUSH r0"  do a_line
      when EK[E2[s]] == 41 or TYK[ET[s]] == 13 { gzn = TYS[ET[s]]  do zero_at }
      gi = E2[s]  gity = ET[s]  gio = 0  do init_at
      text ETX "POP r0"  do a_line
    }
  }
}

; ---- a double's constant ----
act dconst {  ; dres: the double nearest the decimal constant of node gd (D * 10^E, D its digits): A / B with
  ; A = D (times 10^E if E >= 0), B = 10^-E (else 1); q = A * 2^s / B, its leading 1 at bit 62 or 63, what remains
  ; kept in the lowest; rounded once (cb/float.b)
  shares ba bb bc bd bix bk bn bt bgv dexp djm djn dres dsgn dsig gd nb1 nb2 nb3
  local t o l q c ex esign efrac afterdot la lb sh rem
  t = PT[E1[gd]]
  o = TKO[t]
  l = TKL[t]
  do bg_start
  bgv = 0  do bg_set
  efrac = 0
  afterdot = 0
  q = 0
  walk {
    close when q >= l
    c = SRCT[o + q]
    close when c == 101 or c == 69
    when c == 46 { afterdot = 1 } else {
      bk = 10  do bg_mul
      bk = c - 48  do bg_add
      when afterdot == 1 { efrac += 1 }
    }
    q += 1
  }
  ex = 0
  esign = 0
  when q < l {
    q += 1
    when SRCT[o + q] == 45 { esign = 1  q += 1 } else when SRCT[o + q] == 43 { q += 1 }
    walk { close when q >= l  c = SRCT[o + q]  close when c < 48 or c > 57  ex = ex * 10 + c - 48  q += 1 }
  }
  ; the power of ten: E = ex - efrac (with its sign), as a count up (pu) or down (pd)
  pu = 0
  pd = 0
  when esign == 0 and ex >= efrac { pu = ex - efrac } else when esign == 0 { pd = efrac - ex } else { pd = ex + efrac }
  when nb1 == 0 { dres = 0 } else {
    walk j from 0 to pu { bk = 10  do bg_mul }
    ; A in BG3, B in BG2
    do bg_save
    bgv = 1  do bg_set
    walk j from 0 to pd { bk = 10  do bg_mul }
    do bg_bits  lb = bb
    do bg_copy
    do bg_load
    do bg_bits  la = bb
    ; s = 63 - (la - lb): A * 2^s / B in (2^62, 2^64)
    sh = 63 + lb - la
    when sh < 0x8000000000000000 { bn = sh  do bg_shl } else {
      do bg_swap  bn = 0 - sh  do bg_shl  do bg_swap
    }
    ; q, a bit at a time: A' in BG1, B' in BG3, B' shifted in BG2
    do bg_swap  do bg_save  do bg_swap
    q = 0
    walk k from 0 to 64 {
      bit = 63 - k
      do bg_swap  do bg_load  bn = bit  do bg_shl  do bg_swap
      do bg_cmp
      when bc != 0 { do bg_sub  q = q | (1 << bit) }
    }
    when nb1 != 0 { q = q | 1 }
    dsig = q
    dsgn = 0
    dexp = 1085 - sh
    when dsig >= 0x8000000000000000 { djm = dsig  djn = 1  do fl_jam  dsig = djm  dexp += 1 }
    do fl_round
  }
}

; ---- the program ----
act g_function {  ; function gfn: an act's shape, its arguments copied into its frame
  shares cfrom cto en gd gf gfn gg ge gi gio gity gstm gzn nasm nlab nloop nty rt tb ty ys
  local f fr off
  f = gfn
  gf = f  do a_fname
  ASM[nasm] = 58
  nasm += 1
  do a_nl
  fr = (FNF[f] + 15) / 16 * 16
  text ETX "PUSH r5"  do a_line
  text ETX "COPY r5 r4"  do a_line
  text ETX "SUBI r4 "  en = fr  do a_ins_n
  text ETX "LOAD8 r11 - - 1 V_B_CA"  do a_line
  off = 0
  walk j from 0 to FNPC[f] {
    ty = FPT[FNP[f] + j]
    when TYK[ty] == 14 {
      text ETX "COPY r0 r11"  do a_line
      text ETX "ADDI r0 "  en = off  do a_ins_n
      off += (TYS[ty] + 7) / 8 * 8
    } else {
      text ETX "LOAD8 r0 r11 - 1 "  do a_t  en = off  do a_n  do a_nl
      off += 8
    }
    text ETX "COPY r1 r5"  do a_line
    text ETX "SUBI r1 "  en = FPO[FNP[f] + j]  do a_ins_n
    ty = FPT[FNP[f] + j]
    do st_ty
  }
  gstm = FNB[f]  do g_stmt
  ; falling off the end: 0 (as main must)
  text ETX "SET r0 0"  do a_line
  text ETX "Cr"  do a_t  en = f  do a_n
  ASM[nasm] = 58
  nasm += 1
  do a_nl
  text ETX "STORE8 - - 1 V_cret r0"  do a_line
  text ETX "COPY r4 r5"  do a_line
  text ETX "POP r5"  do a_line
  text ETX "RET"  do a_line
}

act gen_all {  ; the program: its start, its globals' initializers, every function, the globals, strings, Csdiv
  shares cfrom cto en gd ge gf gfn gg gi gio gity gstm gzn nasm nfn ngv nlab nloop nstr nty rt ta tb teq ty ys
  local mf
  make ASM 1 << 26
  make STRS 1 << 16
  make LBRK 256
  make LCON 256
  nasm = 0
  nlab = 0
  nstr = 0
  nloop = 0
  ; main
  mf = 0
  text TF "main"
  walk f from 0 to nfn {
    ta = FNTK[f]
    do tok_is
    when teq == 1 and FNB[f] != 0 { mf = f + 1 }
  }
  when mf == 0 { say "cb: no main\n"  end 1 }
  ; the start: the library ready, the globals set, main(argc, argv), and the library's exit with what it gives
  text ETX "STORE8 - - 1 V__sp r4"  do a_line
  text ETX "CALL A_c_init"  do a_line
  text ETX "CALL Cinit"  do a_line
  text ETX "LOAD8 r11 - - 1 V_B_CA"  do a_line
  text ETX "LOAD8 r0 r4 - 1 0"  do a_line
  text ETX "STORE8 r11 - 1 0 r0"  do a_line
  text ETX "COPY r0 r4"  do a_line
  text ETX "ADDI r0 8"  do a_line
  text ETX "STORE8 r11 - 1 8 r0"  do a_line
  ; the environment: past argv's end, for getenv
  text ETX "LOAD8 r0 r4 - 1 0"  do a_line
  text ETX "ADDI r0 2"  do a_line
  text ETX "SHLI r0 3"  do a_line
  text ETX "ADD r0 r4"  do a_line
  text ETX "STORE8 - - 1 V_cenvp r0"  do a_line
  text ETX "CALL "  do a_t  gf = mf - 1  do a_fname  do a_nl
  text ETX "LOAD8 r11 - - 1 V_B_CA"  do a_line
  text ETX "STORE8 r11 - 1 0 r0"  do a_line
  text ETX "CALL A_c_exit"  do a_line
  ; the globals' initializers, before main
  text ETX "Cinit:"  do a_line
  text ETX "PUSH r5"  do a_line
  text ETX "COPY r5 r4"  do a_line
  walk g from 0 to ngv {
    when GVD[g] == 1 and GVI[g] != 0 {
      text ETX "SET r0 "  do a_t  gg = g  do a_gname  do a_nl
      text ETX "PUSH r0"  do a_line
      gi = GVI[g]  gity = GVT[g]  gio = 0  do init_at
      text ETX "POP r0"  do a_line
    }
  }
  text ETX "COPY r4 r5"  do a_line
  text ETX "POP r5"  do a_line
  text ETX "RET"  do a_line
  walk f from 0 to nfn { when FNB[f] != 0 { gfn = f  do g_function } }
  ; signed division: r0 / r1, truncated toward 0: the quotient in r0, the remainder (with r0's sign) in r2
  text ETX "Csdiv:"  do a_line
  text ETX "SET r8 0"  do a_line
  text ETX "SET r9 0"  do a_line
  text ETX "CMPI r0 0"  do a_line  text ETX "JGE Csdiv1"  do a_line
  text ETX "SET r8 1"  do a_line  text ETX "COPY r10 r0"  do a_line  text ETX "SET r0 0"  do a_line  text ETX "SUB r0 r10"  do a_line
  text ETX "Csdiv1:"  do a_line
  text ETX "CMPI r1 0"  do a_line  text ETX "JGE Csdiv2"  do a_line
  text ETX "SET r9 1"  do a_line  text ETX "COPY r10 r1"  do a_line  text ETX "SET r1 0"  do a_line  text ETX "SUB r1 r10"  do a_line
  text ETX "Csdiv2:"  do a_line
  text ETX "SET r2 0"  do a_line
  text ETX "DIVREM r1"  do a_line
  text ETX "CMP r8 r9"  do a_line  text ETX "JE Csdiv3"  do a_line
  text ETX "COPY r10 r0"  do a_line  text ETX "SET r0 0"  do a_line  text ETX "SUB r0 r10"  do a_line
  text ETX "Csdiv3:"  do a_line
  text ETX "CMPI r8 0"  do a_line  text ETX "JE Csdiv4"  do a_line
  text ETX "COPY r10 r2"  do a_line  text ETX "SET r2 0"  do a_line  text ETX "SUB r2 r10"  do a_line
  text ETX "Csdiv4:"  do a_line
  text ETX "RET"  do a_line
  ; the globals: their space, zero (initialized by Cinit)
  walk g from 0 to ngv {
    when GVD[g] == 1 {
      text ETX "SPACE "  do a_t  gg = g  do a_gname
      ASM[nasm] = 32
      nasm += 1
      en = TYS[GVT[g]]
      when en == 0 { en = 1 }
      do a_n  do a_nl
    }
  }
  ; the strings: their bytes, the escapes read, and a 0
  walk si from 0 to nstr { gd = STRS[si]  en = si  do a_string }
}

act a_string {  ; TEXT Cs<en> with the bytes of string node gd (its pieces joined), and a 0
  shares en gd nasm
  local e
  e = gd
  text ETX "TEXT Cs"  do a_t  do a_n
  text ETX " \""  do a_t
  walk p from E1[e] to E1[e] + E2[e] {
    t = PT[p]
    q = TKO[t] + 1
    qe = TKO[t] + TKL[t] - 1
    walk {
      close when q >= qe
      c = SRCT[q]
      when c == 92 {
        q += 1
        c = SRCT[q]
        when c == 110 { c = 10 } else when c == 116 { c = 9 } else when c == 114 { c = 13 }
        else when c == 48 and (SRCT[q + 1] < 48 or SRCT[q + 1] > 55) { c = 0 }
        else when c >= 48 and c <= 55 {
          ; octal: up to three digits
          v = 0
          nd = 0
          walk { close when nd == 3 or SRCT[q] < 48 or SRCT[q] > 55  v = v * 8 + SRCT[q] - 48  q += 1  nd += 1 }
          q -= 1
          c = v & 255
        } else when c == 120 {
          v = 0
          walk {
            d = SRCT[q + 1]
            close when not ((d >= 48 and d <= 57) or (d >= 97 and d <= 102) or (d >= 65 and d <= 70))
            when d >= 97 { d = d - 87 } else when d >= 65 { d = d - 55 } else { d = d - 48 }
            v = v * 16 + d
            q += 1
          }
          c = v & 255
        }
      }
      ; every byte as \xHH: nothing in it can be misread
      ASM[nasm] = 92  ASM[nasm + 1] = 120
      d = c >> 4
      when d < 10 { ASM[nasm + 2] = 48 + d } else { ASM[nasm + 2] = 87 + d }
      d = c & 15
      when d < 10 { ASM[nasm + 3] = 48 + d } else { ASM[nasm + 3] = 87 + d }
      nasm += 4
      q += 1
    }
  }
  text ETX "\\x00\""  do a_t
  do a_nl
}
