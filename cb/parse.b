; cb/parse: the preprocessed tokens (cb/pre.b) into C's declarations, types and a tree of statements and expressions,
; each expression typed as it is made (x86-64: char signed, long 64 bits). What the BeTeR kernel's C uses: no switch,
; goto, enum or union types; floating point only as double.
;
;   parse_start                     the types every program has; then parse_all reads PT[0 .. npt)
; Types (TYK): 1 void 2 char 3 signed char 4 unsigned char 5 short 6 unsigned short 7 int 8 unsigned 9 long
;   10 unsigned long 11 double, 12 pointer (TYB to), 13 array (TYB of, TYN how many), 14 struct (TYN: which),
;   15 function (TYB returns, TYN, TYP: its parameters in PAR, TYV 1 if more may follow).
; Expressions (NK): 1 number (NX) 2 string (N1 first token, N2 how many) 3 name (N1 its kind: 1 global, 2 local,
;   3 function; N2 its place: the global's or function's number, or the local's offset below the frame) 4 call (N1 callee, N2
;   arguments in LS from, N3 how many) 5 member (N1 struct, N2 field) 6 member through a pointer 7 index 8 unary
;   (N2: 1 -, 2 ~, 3 !, 4 +) 9 binary (N3 operator) 10 assignment (N3: 0 or the operator) 11 ?: 12 , 13 cast
;   15 & 16 * 17 ++/-- before (N2 1 or -1) 18 after 19 a double constant (N1 its token)
; Statements: 30 block (N1 in LS from, N2 how many) 31 expression 32 if (N1, N2, N3 or 0) 33 while 34 for (N1 N2 N3
;   each or 0, N4 body) 35 do (N1 body, N2 condition) 36 return (N1 or 0) 37 break 38 continue 39 a local's
;   start (N1 its offset below the frame, N2 its initializer or 0, NT its type) 40 nothing 41 an initializer list (N1 in LS from, N2 how many)
; Operators (N3 of 9 and 10): the punctuator's class (TC): * / % + - << >> < > <= >= == != & ^ | && ||
use "pre.b"

whole TC u16        ; per preprocessed token: 0 a name, 1 .. 33 a keyword, 100 + a punctuator, 200 number,
                    ; 201 string, 202 character
whole KH u64        ; keywords and punctuators by their text: hash, class
whole KV u16
whole KWS u8
whole TYK u8
whole TYB u32
whole TYN u32
whole TYP u32
whole TYV u8
whole TYS u64
whole TYA u64
whole PTRC u32      ; per type: its pointer type, once made
whole PAR u32       ; functions' parameters' types
whole SFF u32       ; per struct: its first field, how many, whether complete, its tag token
whole SFC u32
whole SCP u8
whole STG u32
whole STT u32       ; per struct: its tag (a token), 0 if none
whole FDTK u32      ; per field: its name (token), type, offset
whole FDT u32
whole FDO u64
whole TGH u64       ; struct tags: hash, type
whole TGT u32
whole SYH u64       ; names in scope: hash, token, kind (1 global, 2 local, 3 function, 4 typedef), type, value
whole SYTK u32
whole SYK u8
whole SYTY u32
whole SYV u64
whole SYST u8        ; per name: 1 if static (seen only in its own file)
whole SCS u32       ; scopes: where each began
whole GVS u32       ; globals: symbol, initializer, defined here
whole GVI u32
whole GVD u8
whole GVT u32       ; per global: its type, its name (a token)
whole GVTK u32
whole FNS u32       ; functions: symbol, body, frame size, first parameter symbol, how many
whole FNB u32
whole FNF u64
whole FNP u32
whole FNPC u32
whole FNTY u32      ; per function: its type, its name (a token)
whole FNTK u32
whole FPO u64       ; parameters, from FNP: each one's offset below the frame and type
whole FPT u32
whole EK u8         ; the tree
whole E1 u32
whole E2 u32
whole E3 u32
whole E4 u32
whole ET u32
whole EX u64
whole ETK u32
whole LS u32        ; lists, and the stack they are gathered on
whole LT u32
whole CTX u8        ; a message's text

act parse_start {
  shares kc knn nfd nfn nfp ngv nkh nls nlt npar npt nsc nst nsy ntg nty ta th
  make TC npt + 1
  make KH 1024
  make KV 1024
  make TYK 65536  make TYB 65536  make TYN 65536  make TYP 65536  make TYV 65536  make TYS 65536  make TYA 65536
  make PTRC 65536
  make PAR 65536
  make SFF 1024  make SFC 1024  make SCP 1024  make STG 1024  make STT 1024
  make FDTK 8192  make FDT 8192  make FDO 8192
  make TGH 1024  make TGT 1024
  make SYH 65536  make SYTK 65536  make SYK 65536  make SYTY 65536  make SYV 65536  make SYST 65536
  make SCS 1024
  make GVS 8192  make GVI 8192  make GVD 8192  make GVT 8192  make GVTK 8192
  make FNS 4096  make FNB 4096  make FNF 4096  make FNP 4096  make FNPC 4096  make FNTY 4096  make FNTK 4096
  make FPO 65536  make FPT 65536
  nfp = 0
  make EK 1 << 20  make E1 1 << 20  make E2 1 << 20  make E3 1 << 20  make E4 1 << 20  make ET 1 << 20  make EX 1 << 20
  make ETK 1 << 20
  make LS 1 << 20
  make LT 1 << 16
  knn = 1
  nls = 0
  nlt = 0
  nsy = 0
  nsc = 0
  ngv = 0
  nfn = 0
  nfd = 0
  nst = 0
  ntg = 0
  npar = 0
  ; the basic types, 1 .. 11, and their sizes
  nty = 12
  walk k from 1 to 12 { TYK[k] = k }
  TYS[1] = 1  TYA[1] = 1
  TYS[2] = 1  TYA[2] = 1  TYS[3] = 1  TYA[3] = 1  TYS[4] = 1  TYA[4] = 1
  TYS[5] = 2  TYA[5] = 2  TYS[6] = 2  TYA[6] = 2
  TYS[7] = 4  TYA[7] = 4  TYS[8] = 4  TYA[8] = 4
  TYS[9] = 8  TYA[9] = 8  TYS[10] = 8  TYA[10] = 8  TYS[11] = 8  TYA[11] = 8
  ; keywords 1 .. 33, punctuators 100 on
  text KWS "typedef static extern const volatile register void char short int long signed unsigned double float struct union enum if else while for do return break continue sizeof switch case default goto inline _Bool "
  kc = 1
  do kw_table
  text KWS "( ) [ ] { } ; , . -> ++ -- & * + - ~ ! / % << >> < > <= >= == != ^ | && || ? : = *= /= %= += -= <<= >>= &= ^= |= ... # "
  kc = 100
  do kw_table
  ; every token's class
  walk i from 0 to npt {
    t = PT[i]
    k = TKK[t]
    when k == 2 { TC[i] = 200 } else when k == 3 { TC[i] = 201 } else when k == 4 { TC[i] = 202 } else {
      ta = t
      do tok_hash
      s = (th * 0x9e3779b97f4a7c15) >> 54
      c0 = 0
      walk {
        close when KV[s] == 0
        when KH[s] == th { c0 = KV[s]  close }
        s = (s + 1) & 1023
      }
      TC[i] = c0
    }
  }
}

act kw_table {  ; the words of KWS, classes kc on
  shares kc
  st = 0
  walk q from 0 to #KWS {
    when KWS[q] == 32 {
      h = 1469598103934665603
      walk j from st to q { h = (h ^ KWS[j]) * 1099511628211 }
      s = (h * 0x9e3779b97f4a7c15) >> 54
      walk { close when KV[s] == 0  s = (s + 1) & 1023 }
      KH[s] = h
      KV[s] = kc
      kc += 1
      st = q + 1
    }
  }
}

; ---- errors ----
act cperr {  ; what could not be read, and where: the tokens around pp
  shares pp npt
  say "cb: cannot read the C here (class ", TC[pp], "): "
  walk i from pp to pp + 12 {
    when i < npt {
      t = PT[i]
      make CTX TKL[t]
      walk j from 0 to TKL[t] { CTX[j] = SRCT[TKO[t] + j] }
      say raw CTX TKL[t], " "
    }
  }
  say "\n"
  end 1
}
act want {  ; the token at pp is of class wc; past it
  shares pp wc
  when TC[pp] != wc { do cperr }
  pp += 1
}

; ---- types ----
act ty_ptr {  ; rt: a pointer to tb
  shares nty rt tb
  when PTRC[tb] == 0 {
    TYK[nty] = 12  TYB[nty] = tb  TYS[nty] = 8  TYA[nty] = 8
    PTRC[tb] = nty
    nty += 1
  }
  rt = PTRC[tb]
}
act ty_arr {  ; rt: tn of tb
  shares nty rt tb tn
  TYK[nty] = 13  TYB[nty] = tb  TYN[nty] = tn  TYS[nty] = TYS[tb] * tn  TYA[nty] = TYA[tb]
  rt = nty
  nty += 1
}
act is_int {  ; yi: type ty is an integer
  shares ty yi
  yi = 0
  when TYK[ty] >= 2 and TYK[ty] <= 10 { yi = 1 }
}
act is_arith {  ; ya: an integer or double
  shares ty ya
  ya = 0
  when TYK[ty] >= 2 and TYK[ty] <= 11 { ya = 1 }
}
act decay {  ; ty: an array as a pointer to its first, a function as a pointer to it
  shares nty rt tb ty
  when TYK[ty] == 13 { tb = TYB[ty]  do ty_ptr  ty = rt }
  else when TYK[ty] == 15 { tb = ty  do ty_ptr  ty = rt }
}
act promote {  ; ty: char and short as int
  shares ty
  when TYK[ty] >= 2 and TYK[ty] <= 6 { ty = 7 }
}
act usual {  ; ty: the type ua and ub are both taken to (C's usual arithmetic conversions)
  shares ty ua kub
  ty = ua  do promote  a = ty
  ty = kub  do promote  b = ty
  when a == 11 or b == 11 { ty = 11 }
  else when a == 10 or b == 10 { ty = 10 }
  else when a == 9 or b == 9 { ty = 9 }
  else when a == 8 or b == 8 { ty = 8 }
  else { ty = 7 }
}

; ---- names ----
act sym_find {  ; sf: the name at token ta, innermost first (+1), 0 if none
  shares sf ta tb teq th nsy
  do tok_hash
  sf = 0
  walk k from 0 to nsy {
    i = nsy - 1 - k
    when SYH[i] == th {
      tb = SYTK[i]
      do tok_same
      when teq == 1 { sf = i + 1  close }
    }
  }
}
act sym_add {  ; a name: token ta, kind sk, type sty, value sv
  shares nsy sk sty sv ta th
  do tok_hash
  SYH[nsy] = th  SYTK[nsy] = ta  SYK[nsy] = sk  SYTY[nsy] = sty  SYV[nsy] = sv  SYST[nsy] = 0
  nsy += 1
}
act is_typename {  ; yt: the token at pp begins a type
  shares pp sf ta tb teq th yt
  c = TC[pp]
  yt = 0
  when c >= 1 and c <= 17 { yt = 1 }
  when c == 33 { yt = 1 }
  when c == 0 {
    ta = PT[pp]
    do sym_find
    when sf != 0 { when SYK[sf - 1] == 4 { yt = 1 } }
  }
}

; ---- nodes ----
act node {  ; rn: a node of kind nk, fields n1 .. n4, type nt, at token pp
  shares n1 n2 n3 n4 nk knn knt pp krn
  krn = knn
  EK[krn] = nk  E1[krn] = n1  E2[krn] = n2  E3[krn] = n3  E4[krn] = n4  ET[krn] = knt  ETK[krn] = pp  EX[krn] = 0
  knn += 1
  n1 = 0  n2 = 0  n3 = 0  n4 = 0
}
act list_end {  ; the items gathered since lfrom: into LS (lstart, lcount)
  shares klcount klfrom lstart nls nlt
  lstart = nls
  klcount = nlt - klfrom
  walk j from klfrom to nlt { LS[nls] = LT[j]  nls += 1 }
  nlt = klfrom
}

; ---- constants ----
act num_value {  ; rn: a number node for the number token at pp (an integer; a double is node 19)
  shares n1 nk knn knt pp krn
  t = PT[pp]
  o = TKO[t]
  l = TKL[t]
  isf = 0
  hx0 = 0
  when l > 1 and SRCT[o] == 48 and (SRCT[o + 1] == 120 or SRCT[o + 1] == 88) { hx0 = 1 }
  when hx0 == 0 { walk j from 0 to l { c = SRCT[o + j]  when c == 46 or c == 101 or c == 69 { isf = 1 } } }
  when isf == 1 {
    n1 = pp  nk = 19  knt = 11  do node
  } else {
    v = 0
    q = o
    when hx0 == 1 { q = o + 2 }
    us = 0
    lg = 0
    walk {
      close when q >= o + l
      c = SRCT[q]
      when c == 117 or c == 85 { us = 1 }
      else when c == 108 or c == 76 { lg = 1 }
      else when hx0 == 1 {
        d = c - 48
        when c >= 97 { d = c - 87 } else when c >= 65 { d = c - 55 }
        v = v * 16 + d
      } else when c == 48 and q == o and l > 1 {
        ; octal
        hx0 = 2
      } else when hx0 == 2 { v = v * 8 + c - 48 } else { v = v * 10 + c - 48 }
      q += 1
    }
    ; its type: the first of int, unsigned, long, unsigned long that holds it (decimal: no unsigned without u)
    ty = 7
    when us == 1 { ty = 8 }
    when lg == 1 { ty = 9  when us == 1 { ty = 10 } }
    when ty == 7 and v > 0x7fffffff { when hx0 != 0 and v <= 0xffffffff { ty = 8 } else { ty = 9 } }
    when ty == 8 and v > 0xffffffff { ty = 10 }
    when ty == 9 and v > 0x7fffffffffffffff { ty = 10 }
    nk = 1  knt = ty  do node
    EX[krn] = v
  }
}
act char_value {  ; cv: the value of the character token at pp
  shares cv pp
  t = PT[pp]
  o = TKO[t] + 1
  c = SRCT[o]
  cv = c
  when c == 92 {
    e = SRCT[o + 1]
    cv = e
    when e == 110 { cv = 10 } else when e == 116 { cv = 9 } else when e == 114 { cv = 13 } else when e == 48 { cv = 0 }
    else when e == 92 { cv = 92 } else when e == 39 { cv = 39 } else when e == 34 { cv = 34 }
  }
  when cv >= 128 { cv = cv - 256 }
}
act ceval {  ; cv: the value of the constant expression ce
  shares ce cv
  local e a b k o
  e = ce
  k = EK[e]
  cv = 0
  when k == 1 { cv = EX[e] }
  when k == 13 { ce = E1[e]  do ceval }
  when k == 8 { ce = E1[e]  do ceval  when E2[e] == 1 { cv = 0 - cv } else when E2[e] == 2 { cv = ~cv } else when E2[e] == 3 { cv = cv == 0 } }
  when k == 9 {
    ce = E1[e]  do ceval  a = cv
    ce = E2[e]  do ceval  b = cv
    o = E3[e]
    when o == 113 { cv = a * b } else when o == 118 { cv = a / b } else when o == 119 { cv = a % b }
    else when o == 114 { cv = a + b } else when o == 115 { cv = a - b }
    else when o == 120 { cv = a << b } else when o == 121 { cv = a >> b }
    else when o == 112 { cv = a & b } else when o == 128 { cv = a ^ b } else when o == 129 { cv = a | b }
  }
}

; ---- expressions ----
act ex_primary {
  shares cv n1 n2 nk knn knt nty pp krn rt sf ta tb teq th wc
  local c t0 s
  c = TC[pp]
  when c == 200 { do num_value  pp += 1 }
  else when c == 202 { do char_value  nk = 1  knt = 7  do node  EX[krn] = cv  pp += 1 }
  else when c == 201 {
    t0 = pp
    walk { close when TC[pp] != 201  pp += 1 }
    ; its type: char[the bytes + 1]; the bytes are counted where it is written out
    tb = 2  do ty_ptr
    n1 = t0  n2 = pp - t0  nk = 2  knt = rt  do node
  } else when c == 0 {
    ta = PT[pp]
    do sym_find
    when sf == 0 { do cperr }
    s = sf - 1
    n1 = SYK[s]  n2 = SYV[s]  nk = 3  knt = SYTY[s]  do node
    pp += 1
  } else when c == 100 {
    pp += 1
    do ex_expr
    wc = 101  do want
  } else { do cperr }
}

act ex_postfix {
  shares klcount klfrom lstart n1 n2 n3 nk nlt knn knt nty pp krn rt ta tb teq th ty wc
  local a c f s i b0 lf0
  do ex_primary
  a = krn
  walk {
    c = TC[pp]
    when c == 102 {
      ; a[i]: what a points to (or i, written i[a])
      pp += 1
      do ex_expr
      i = krn
      wc = 103  do want
      ty = ET[a]  do decay
      when TYK[ty] != 12 { ty = ET[i]  do decay }
      n1 = a  n2 = i  nk = 7  knt = TYB[ty]  do node
      a = krn
    } else when c == 100 {
      pp += 1
      lf0 = nlt
      walk {
        close when TC[pp] == 101
        do ex_assign
        LT[nlt] = krn
        nlt += 1
        when TC[pp] == 107 { pp += 1 }
      }
      pp += 1
      klfrom = lf0  do list_end
      ty = ET[a]
      when TYK[ty] == 12 { ty = TYB[ty] }
      n1 = a  n2 = lstart  n3 = klcount  nk = 4  knt = TYB[ty]  do node
      a = krn
    } else when c == 108 or c == 109 {
      pp += 1
      ty = ET[a]
      when c == 109 { ty = TYB[ty] }
      s = TYN[ty]
      f = 0
      ta = PT[pp]
      walk j from SFF[s] to SFF[s] + SFC[s] {
        tb = FDTK[j]
        do tok_same
        when teq == 1 { f = j + 1  close }
      }
      when f == 0 { do cperr }
      pp += 1
      n1 = a  n2 = f - 1
      when c == 108 { nk = 5 } else { nk = 6 }
      knt = FDT[f - 1]
      do node
      a = krn
    } else when c == 110 or c == 111 {
      pp += 1
      n1 = a
      when c == 110 { n2 = 1 } else { n2 = 0xffffffff }
      nk = 18  knt = ET[a]  do node
      a = krn
    } else { close }
  }
  krn = a
}

act type_name {  ; rt: a type written in a cast or sizeof (a declaration with no name)
  shares bty dname pp rt sto
  do decl_spec
  rt = bty
  do declarator
}

act ex_unary {
  shares bty cv dname n1 n2 nk knn knt nty pp krn rt sf sto ta tb teq th ty wc yt
  local c a t1
  c = TC[pp]
  when c == 110 or c == 111 {
    pp += 1
    do ex_unary
    n1 = krn
    when c == 110 { n2 = 1 } else { n2 = 0xffffffff }
    nk = 17  knt = ET[krn]  do node
  } else when c == 112 {
    pp += 1
    do ex_unary
    a = krn
    tb = ET[a]  do ty_ptr
    n1 = a  nk = 15  knt = rt  do node
  } else when c == 113 {
    pp += 1
    do ex_unary
    a = krn
    ty = ET[a]  do decay
    n1 = a  nk = 16  knt = TYB[ty]  do node
  } else when c == 114 or c == 115 or c == 116 or c == 117 {
    pp += 1
    do ex_unary
    a = krn
    ty = ET[a]
    when c != 117 { do promote }
    when c == 117 { ty = 7 }
    n1 = a
    when c == 115 { n2 = 1 } else when c == 116 { n2 = 2 } else when c == 117 { n2 = 3 } else { n2 = 4 }
    nk = 8  knt = ty  do node
  } else when c == 27 {
    ; sizeof (a type) or sizeof an expression: its size, as a number
    pp += 1
    t1 = 0
    when TC[pp] == 100 {
      pp += 1
      do is_typename
      pp -= 1
      when yt == 1 { pp += 1  do type_name  t1 = rt  wc = 101  do want }
    }
    when t1 == 0 { do ex_unary  t1 = ET[krn]  when EK[krn] == 2 { t1 = 0 } }
    nk = 1  knt = 10  do node
    when t1 == 0 { EX[krn] = 0 } else { EX[krn] = TYS[t1] }
    when t1 == 0 {
      ; a string's size: its bytes and the 0 (sizeof "..." is not in the kernel)
      do cperr
    }
  } else when c == 100 {
    pp += 1
    do is_typename
    when yt == 1 {
      do type_name
      t1 = rt
      wc = 101  do want
      do ex_unary
      n1 = krn  nk = 13  knt = t1  do node
    } else {
      pp -= 1
      do ex_postfix
    }
  } else { do ex_postfix }
}

act prec_of {  ; bp: how tightly binary operator class c binds (0: not one)
  shares bp c
  bp = 0
  when c == 131 { bp = 1 } else when c == 130 { bp = 2 } else when c == 129 { bp = 3 } else when c == 128 { bp = 4 }
  else when c == 112 { bp = 5 } else when c == 126 or c == 127 { bp = 6 }
  else when c == 122 or c == 123 or c == 124 or c == 125 { bp = 7 } else when c == 120 or c == 121 { bp = 8 }
  else when c == 114 or c == 115 { bp = 9 } else when c == 113 or c == 118 or c == 119 { bp = 10 }
}

act binary_type {  ; nt: the type of a op b (op the class c)
  shares c n1 n2 knt nty rt tb ty ua kub
  local ta0 tb0
  ty = ET[n1]  do decay  ta0 = ty
  ty = ET[n2]  do decay  tb0 = ty
  when c == 130 or c == 131 or (c >= 122 and c <= 127) { knt = 7 }
  else when c == 120 or c == 121 { ty = ta0  do promote  knt = ty }
  else when c == 114 and TYK[ta0] == 12 { knt = ta0 }
  else when c == 114 and TYK[tb0] == 12 { knt = tb0 }
  else when c == 115 and TYK[ta0] == 12 and TYK[tb0] == 12 { knt = 9 }
  else when c == 115 and TYK[ta0] == 12 { knt = ta0 }
  else { ua = ta0  kub = tb0  do usual  knt = ty }
}

act ex_binary {  ; operators binding at least as tightly as bmin
  shares bmin bp c n1 n2 n3 nk knn knt nty pp krn rt tb ty ua kub
  local a b m op q
  m = bmin
  do ex_unary
  a = krn
  walk {
    c = TC[pp]
    do prec_of
    close when bp == 0 or bp < m
    op = c
    q = bp
    pp += 1
    bmin = q + 1
    do ex_binary
    b = krn
    c = op
    n1 = a  n2 = b
    do binary_type
    n1 = a  n2 = b  n3 = op  nk = 9  do node
    a = krn
  }
  krn = a
}

act ex_cond {
  shares bmin n1 n2 n3 nk knn knt nty pp krn rt tb ty ua kub wc
  local a b e t1 t2
  bmin = 1
  do ex_binary
  a = krn
  when TC[pp] == 132 {
    pp += 1
    do ex_expr
    b = krn
    wc = 133  do want
    do ex_cond
    e = krn
    ty = ET[b]  do decay  t1 = ty
    ty = ET[e]  do decay  t2 = ty
    when TYK[t1] == 12 { knt = t1 } else when TYK[t2] == 12 { knt = t2 } else when TYK[t1] == 1 { knt = 1 }
    else { ua = t1  kub = t2  do usual  knt = ty }
    n1 = a  n2 = b  n3 = e  nk = 11  do node
  } else { krn = a }
}

act ex_assign {
  shares n1 n2 n3 nk knn knt pp krn
  local a c op
  do ex_cond
  a = krn
  c = TC[pp]
  when c >= 134 and c <= 144 {
    pp += 1
    do ex_assign
    op = 0
    when c == 135 { op = 113 } else when c == 136 { op = 118 } else when c == 137 { op = 119 }
    else when c == 138 { op = 114 } else when c == 139 { op = 115 } else when c == 140 { op = 120 }
    else when c == 141 { op = 121 } else when c == 142 { op = 112 } else when c == 143 { op = 128 } else when c == 144 { op = 129 }
    n1 = a  n2 = krn  n3 = op  nk = 10  knt = ET[a]  do node
  }
}

act ex_expr {
  shares n1 n2 nk knn knt pp krn
  local a
  do ex_assign
  walk {
    close when TC[pp] != 107
    a = krn
    pp += 1
    do ex_assign
    n1 = a  n2 = krn  nk = 12  knt = ET[krn]  do node
  }
}

; ---- declarations ----
act struct_body {  ; the fields of struct s, laid out (pp at {)
  shares bty dname nfd pp rt s sto wc
  local off al f0 b0 ss
  ss = s
  pp += 1
  off = 0
  al = 1
  f0 = nfd
  walk {
    close when TC[pp] == 105
    do decl_spec
    b0 = bty
    walk {
      rt = b0
      do declarator
      a = TYA[rt]
      off = (off + a - 1) / a * a
      FDTK[nfd] = PT[dname]  FDT[nfd] = rt  FDO[nfd] = off
      nfd += 1
      off += TYS[rt]
      when a > al { al = a }
      close when TC[pp] != 107
      pp += 1
    }
    wc = 106  do want
  }
  pp += 1
  SFF[ss] = f0
  SFC[ss] = nfd - f0
  SCP[ss] = 1
  TYS[STG[ss]] = (off + al - 1) / al * al
  TYA[STG[ss]] = al
}

act decl_spec {  ; bty: the type the specifiers say; sto: 1 typedef, 2 static, 3 extern, 0 none
  shares bty nst ntg nty pp s sf sto ta tb teq th
  local nsig nuns nshort nlong nchar nint nvoid ndbl tdef c t0 h st
  st = 0
  nsig = 0  nuns = 0  nshort = 0  nlong = 0  nchar = 0  nint = 0  nvoid = 0  ndbl = 0
  tdef = 0
  walk {
    c = TC[pp]
    when c == 1 { st = 1 } else when c == 2 { st = 2 } else when c == 3 { st = 3 }
    else when c == 4 or c == 5 or c == 6 or c == 32 { }
    else when c == 7 { nvoid = 1 } else when c == 8 { nchar = 1 } else when c == 9 { nshort = 1 }
    else when c == 10 { nint = 1 } else when c == 11 { nlong += 1 } else when c == 12 { nsig = 1 }
    else when c == 13 { nuns = 1 } else when c == 14 or c == 15 { ndbl = 1 }
    else when c == 16 or c == 17 {
      ; struct TAG { ... } / struct TAG / struct { ... }
      pp += 1
      t0 = 0
      when TC[pp] == 0 {
        ta = PT[pp]
        do tok_hash
        h = th
        walk j from 0 to ntg { when TGH[j] == h { t0 = TGT[j]  close } }
        when t0 == 0 {
          TYK[nty] = 14  TYN[nty] = nst  STG[nst] = nty  STT[nst] = PT[pp]
          TGH[ntg] = h  TGT[ntg] = nty
          ntg += 1
          t0 = nty
          nty += 1
          nst += 1
        }
        pp += 1
      } else {
        TYK[nty] = 14  TYN[nty] = nst  STG[nst] = nty
        t0 = nty
        nty += 1
        nst += 1
      }
      when TC[pp] == 104 { s = TYN[t0]  do struct_body }
      tdef = t0
      pp -= 1
    } else when c == 0 and tdef == 0 and nvoid + nchar + nshort + nint + nlong + nsig + nuns + ndbl == 0 {
      ta = PT[pp]
      do sym_find
      when sf == 0 { close }
      when SYK[sf - 1] != 4 { close }
      tdef = SYTY[sf - 1]
    } else { close }
    pp += 1
  }
  sto = st
  bty = 7
  when tdef != 0 { bty = tdef }
  else when nvoid == 1 { bty = 1 }
  else when ndbl == 1 { bty = 11 }
  else when nchar == 1 { bty = 2  when nuns == 1 { bty = 4 } else when nsig == 1 { bty = 3 } }
  else when nshort == 1 { bty = 5  when nuns == 1 { bty = 6 } }
  else when nlong > 0 { bty = 9  when nuns == 1 { bty = 10 } }
  else { bty = 7  when nuns == 1 { bty = 8 } }
}

act params {  ; rt: a function returning rt, its parameters from pp (at the token after its '(')
  shares bty cv dname nlt npar nty pp rt sto tb ty wc
  local ret p0 pc v b0 nm
  ret = rt
  pc = 0
  v = 0
  p0 = nlt
  walk {
    close when TC[pp] == 101
    when TC[pp] == 145 { v = 1  pp += 1  next }
    when TC[pp] == 7 and TC[pp + 1] == 101 { pp += 1  next }
    do decl_spec
    rt = bty
    do declarator
    ty = rt
    when TYK[ty] == 13 { tb = TYB[ty]  do ty_ptr }
    when TYK[ty] == 15 { tb = ty  do ty_ptr }
    LT[nlt] = rt
    LT[nlt + 1] = dname
    nlt += 2
    pc += 1
    when TC[pp] == 107 { pp += 1 }
  }
  pp += 1
  TYK[nty] = 15  TYB[nty] = ret  TYN[nty] = npar  TYP[nty] = pc  TYV[nty] = v  TYS[nty] = 1  TYA[nty] = 1
  walk j from 0 to pc { PAR[npar] = LT[p0 + 2 * j]  PAR[npar + 32768] = LT[p0 + 2 * j + 1]  npar += 1 }
  nlt = p0
  rt = nty
  nty += 1
}

act declarator {  ; rt: the type, from rt (the base); dname: where its name is (0 if it has none)
  shares bty ce cv dname nlt npar nty pp krn rt sto tb tn ty wc
  local inner after b dims d myname
  walk {
    close when TC[pp] != 113
    pp += 1
    walk { close when TC[pp] != 4 and TC[pp] != 5  pp += 1 }
    tb = rt  do ty_ptr
  }
  dname = 0
  myname = 0
  inner = 0
  when TC[pp] == 100 and TC[pp + 1] == 113 {
    ; ( declarator ): what is inside applies last
    inner = pp + 1
    d = 1
    pp += 1
    walk { close when d == 0  when TC[pp] == 100 { d += 1 } else when TC[pp] == 101 { d -= 1 }  pp += 1 }
  } else when TC[pp] == 0 {
    myname = pp
    pp += 1
  }
  ; the suffixes: [N] (last first) and (parameters)
  b = rt
  dims = nlt
  walk {
    when TC[pp] == 102 {
      pp += 1
      tn = 0
      when TC[pp] != 103 { do ex_cond  ce = krn  do ceval  tn = cv }
      wc = 103  do want
      LT[nlt] = tn
      nlt += 1
    } else when TC[pp] == 100 {
      pp += 1
      rt = b
      do params
      b = rt
    } else { close }
  }
  walk k from 0 to nlt - dims {
    tb = b
    tn = LT[nlt - 1 - k]
    do ty_arr
    b = rt
  }
  nlt = dims
  rt = b
  dname = myname
  when inner != 0 {
    after = pp
    pp = inner
    do declarator
    pp = after
  }
}

; ---- statements ----
act init_list {  ; rn: an initializer: { ... } (nested), or an expression
  shares klcount klfrom lstart n1 n2 nk nlt knn knt pp krn
  local lf0
  when TC[pp] == 104 {
    pp += 1
    lf0 = nlt
    walk {
      close when TC[pp] == 105
      do init_list
      LT[nlt] = krn
      nlt += 1
      when TC[pp] == 107 { pp += 1 }
    }
    pp += 1
    klfrom = lf0  do list_end
    n1 = lstart  n2 = klcount  nk = 41  knt = 0  do node
  } else { do ex_assign }
}

act local_decl {  ; local declarations, from pp: each a node 39 onto LT (a name is in scope from its declarator on)
  shares bty cv dname fo n1 n2 nk ngv nlt nsy knt pp krn rt sk sto sty sv ta th wc
  local b0 st0 ini al sy g ty0
  do decl_spec
  b0 = bty
  st0 = sto
  walk {
    rt = b0
    do declarator
    ty0 = rt
    ta = PT[dname]
    sy = 0
    g = 0
    ; an array sized by its initializer is placed once the initializer is read
    when st0 == 1 { sk = 4  sty = ty0  sv = 0  do sym_add }
    else when st0 == 2 {
      sk = 1  sty = ty0  sv = ngv  do sym_add
      g = ngv + 1
      GVS[ngv] = nsy - 1  GVI[ngv] = 0  GVD[ngv] = 1  GVT[ngv] = ty0  GVTK[ngv] = ta
      ngv += 1
    } else when TYK[ty0] != 13 or TYN[ty0] != 0 {
      al = TYA[ty0]
      fo = (fo + TYS[ty0] + al - 1) / al * al
      sk = 2  sty = ty0  sv = fo  do sym_add
      sy = nsy
    }
    ini = 0
    when TC[pp] == 134 {
      pp += 1
      do init_list
      ini = krn
    }
    when TYK[ty0] == 13 and TYN[ty0] == 0 and ini != 0 {
      when EK[ini] == 41 { TYN[ty0] = E2[ini] }
      TYS[ty0] = TYS[TYB[ty0]] * TYN[ty0]
      when st0 == 0 {
        al = TYA[ty0]
        fo = (fo + TYS[ty0] + al - 1) / al * al
        ta = PT[dname]
        sk = 2  sty = ty0  sv = fo  do sym_add
        sy = nsy
      }
    }
    when g != 0 { GVI[g - 1] = ini }
    when sy != 0 {
      n1 = SYV[sy - 1]  n2 = ini  nk = 39  knt = ty0  do node
      LT[nlt] = krn
      nlt += 1
    }
    close when TC[pp] != 107
    pp += 1
  }
  wc = 106  do want
}

act block {  ; rn: { ... } (pp at {)
  shares fo klcount klfrom lstart n1 n2 nk nlt knn nsc nsy knt pp krn wc yt
  local lf0
  pp += 1
  SCS[nsc] = nsy
  nsc += 1
  lf0 = nlt
  walk {
    close when TC[pp] == 105
    do is_typename
    when yt == 1 or TC[pp] == 1 or TC[pp] == 2 or TC[pp] == 3 { do local_decl } else {
      do statement
      LT[nlt] = krn
      nlt += 1
    }
  }
  pp += 1
  nsc -= 1
  nsy = SCS[nsc]
  klfrom = lf0  do list_end
  n1 = lstart  n2 = klcount  nk = 30  knt = 0  do node
}

act statement {
  shares fo klcount klfrom lstart n1 n2 n3 n4 nk nlt knn nsc nsy knt pp krn wc yt
  local c a b e d lf0
  c = TC[pp]
  when c == 104 { do block }
  else when c == 19 {
    pp += 1  wc = 100  do want
    do ex_expr  a = krn
    wc = 101  do want
    do statement  b = krn
    e = 0
    when TC[pp] == 20 { pp += 1  do statement  e = krn }
    n1 = a  n2 = b  n3 = e  nk = 32  knt = 0  do node
  } else when c == 21 {
    pp += 1  wc = 100  do want
    do ex_expr  a = krn
    wc = 101  do want
    do statement
    n1 = a  n2 = krn  nk = 33  knt = 0  do node
  } else when c == 23 {
    pp += 1
    do statement  a = krn
    when TC[pp] != 21 { do cperr }
    pp += 1  wc = 100  do want
    do ex_expr  b = krn
    wc = 101  do want
    wc = 106  do want
    n1 = a  n2 = b  nk = 35  knt = 0  do node
  } else when c == 22 {
    ; for: its own scope, for a declaration in it
    pp += 1  wc = 100  do want
    SCS[nsc] = nsy
    nsc += 1
    a = 0
    do is_typename
    when yt == 1 {
      lf0 = nlt
      do local_decl
      klfrom = lf0  do list_end
      n1 = lstart  n2 = klcount  nk = 30  knt = 0  do node
      a = krn
    } else {
      when TC[pp] != 106 { do ex_expr  n1 = krn  nk = 31  knt = 0  do node  a = krn }
      wc = 106  do want
    }
    b = 0
    when TC[pp] != 106 { do ex_expr  b = krn }
    wc = 106  do want
    e = 0
    when TC[pp] != 101 { do ex_expr  e = krn }
    wc = 101  do want
    do statement
    d = krn
    nsc -= 1
    nsy = SCS[nsc]
    n1 = a  n2 = b  n3 = e  n4 = d  nk = 34  knt = 0  do node
  } else when c == 24 {
    pp += 1
    a = 0
    when TC[pp] != 106 { do ex_expr  a = krn }
    wc = 106  do want
    n1 = a  nk = 36  knt = 0  do node
  } else when c == 25 { pp += 1  wc = 106  do want  nk = 37  knt = 0  do node }
  else when c == 26 { pp += 1  wc = 106  do want  nk = 38  knt = 0  do node }
  else when c == 106 { pp += 1  nk = 40  knt = 0  do node }
  else {
    do ex_expr
    n1 = krn
    wc = 106  do want
    nk = 31  knt = 0  do node
  }
}

; ---- the program ----
act parse_all {  ; every declaration and function in PT; a file's static names are not seen in the files after it
  shares bty dname fo knn krn nfiles nfn nfp ngv nlt npt nsc nsy pp rt sf sk sto sty sv ta tb teq th wc
  local b0 st0 pty fsym f g ini p00 fi
  pp = 0
  fi = 0
  walk {
    close when pp >= npt
    walk {
      close when fi + 1 >= nfiles
      close when pp < PTF[fi + 1]
      walk i from 0 to nsy { when SYST[i] == 1 { SYH[i] = 0 } }
      fi += 1
    }
    when TC[pp] == 106 { pp += 1  next }
    p00 = pp
    do decl_spec
    b0 = bty
    st0 = sto
    when TC[pp] == 106 { pp += 1  next }
    walk {
      rt = b0
      do declarator
      ta = PT[dname]
      when st0 == 1 { sk = 4  sty = rt  sv = 0  do sym_add }
      else when TYK[rt] == 15 {
        ; a function: once, however often declared
        do sym_find
        f = 0
        when sf != 0 { when SYK[sf - 1] == 3 { f = SYV[sf - 1] + 1 } }
        when f == 0 {
          sk = 3  sty = rt  sv = nfn  do sym_add
          when st0 == 2 { SYST[nsy - 1] = 1 }
          FNS[nfn] = nsy - 1  FNB[nfn] = 0  FNTY[nfn] = rt  FNTK[nfn] = ta
          nfn += 1
          f = nfn
        } else { SYTY[FNS[f - 1]] = rt  FNTY[f - 1] = rt }
        when TC[pp] == 104 {
          ; its body: the parameters are its first locals
          fsym = FNS[f - 1]
          SCS[nsc] = nsy
          nsc += 1
          fo = 0
          FNP[f - 1] = nfp
          FNPC[f - 1] = TYP[rt]
          walk j from 0 to TYP[rt] {
            pty = PAR[TYN[rt] + j]
            fo = (fo + TYS[pty] + 7) / 8 * 8
            ta = PT[PAR[TYN[rt] + j + 32768]]
            sk = 2  sty = pty  sv = fo  do sym_add
            FPO[nfp] = fo  FPT[nfp] = pty
            nfp += 1
          }
          do block
          FNB[f - 1] = krn
          FNF[f - 1] = fo
          nsc -= 1
          nsy = SCS[nsc]
          close
        }
      } else {
        do sym_find
        g = 0
        when sf != 0 { when SYK[sf - 1] == 1 { g = SYV[sf - 1] + 1 } }
        ini = 0
        when TC[pp] == 134 { pp += 1  do init_list  ini = krn }
        when TYK[rt] == 13 and TYN[rt] == 0 and ini != 0 {
          when EK[ini] == 41 { TYN[rt] = E2[ini] }
          TYS[rt] = TYS[TYB[rt]] * TYN[rt]
        }
        when g == 0 {
          sk = 1  sty = rt  sv = ngv  do sym_add
          when st0 == 2 { SYST[nsy - 1] = 1 }
          GVS[ngv] = nsy - 1  GVI[ngv] = ini  GVD[ngv] = 0  GVT[ngv] = rt  GVTK[ngv] = ta
          g = ngv + 1
          ngv += 1
        }
        when st0 != 3 { GVD[g - 1] = 1  SYTY[GVS[g - 1]] = rt  GVT[g - 1] = rt }
        when ini != 0 { GVI[g - 1] = ini }
      }
      close when TC[pp] != 107
      pp += 1
    }
    when TC[pp] == 106 { pp += 1 }
    when pp == p00 { do cperr }
  }
}
