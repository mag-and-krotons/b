; front: the compiler's names, `use`, and tokens (bcc.py's expand and lex), in B.

whole ARGP u8       ; the path of the program compiled
whole SYMB u8       ; every name's bytes, one after another
whole SYO u64       ; per name: where its bytes begin, how many
whole SYL u64
whole SYT u64       ; names by hash: 1 + the name (0: an empty slot)
whole IB u8         ; bytes being made into a name
whole SRC u8        ; the program, every `use` in place
whole FIN u8        ; a file being read
whole UPATH u8      ; a path being made
whole UDIR u8
whole SEENB u8      ; the files `use` passes through, as their paths (each ending in a 0 byte)
whole TK u8         ; tokens: kind (1 text, 2 number, 3 name, 4 keyword, 5 sign, 6 the end), value, line
whole TV u64
whole TLINE u64
whole STRB u8       ; texts in quotes: their bytes, where each begins and how long
whole STO u64
whole STL u64
whole Z u8          ; a text about to be written or compared
whole KWT u8
whole KEEP u8        ; the files being expanded, kept while uses inside them are
whole PN u8          ; a path made plain

; ---- names ----
act intern {  ; sym: the name IB[0 .. ibn), made if new
  shares ibn nsym nsymb sym
  local h0 s0 j0
  h0 = 1469598103934665603
  walk j0 from 0 to ibn { h0 = (h0 ^ IB[j0]) * 1099511628211 }
  s0 = (h0 * 0x9e3779b97f4a7c15) >> 46
  walk {
    when SYT[s0] == 0 {
      sym = nsym
      SYO[sym] = nsymb
      SYL[sym] = ibn
      walk j0 from 0 to ibn { SYMB[nsymb + j0] = IB[j0] }
      nsymb += ibn
      nsym += 1
      SYT[s0] = sym + 1
      close
    }
    sym = SYT[s0] - 1
    when SYL[sym] == ibn {
      same = 1
      walk j0 from 0 to ibn { when SYMB[SYO[sym] + j0] != IB[j0] { same = 0  close } }
      close when same == 1
    }
    s0 = (s0 + 1) & 262143
  }
}

act intern_z {  ; sym: the name in Z
  shares ibn
  ibn = #Z
  walk j from 0 to ibn { IB[j] = Z[j] }
  do intern
}

act prefixed {  ; sym: the character pc, then name psym ("@w", "#w")
  shares ibn pc psym
  IB[0] = pc
  walk j from 0 to SYL[psym] { IB[1 + j] = SYMB[SYO[psym] + j] }
  ibn = 1 + SYL[psym]
  do intern
}

act symcmp {  ; cmpr: name sa against name sb, as text: 0 less, 1 the same, 2 more
  shares cmpr sa sb
  cmpr = 1
  la0 = SYL[sa]
  lb0 = SYL[sb]
  lm = la0
  when lb0 < lm { lm = lb0 }
  walk j from 0 to lm {
    ca = SYMB[SYO[sa] + j]
    cb = SYMB[SYO[sb] + j]
    when ca < cb { cmpr = 0  close }
    when ca > cb { cmpr = 2  close }
  }
  when cmpr == 1 {
    when la0 < lb0 { cmpr = 0 }
    when la0 > lb0 { cmpr = 2 }
  }
}

; ---- use: each file's text in place of the line that names it ----
act read_file {     ; FIN: the file at UPATH (a 0 byte after it)
  take FIN from path UPATH
}

act expand {  ; the file at UPATH (its directory: UDIR) into SRC at nsrc, every `use` in it in place
  shares nkeep nseen nsrc upn
  local fstart flen dstart dlen lstart lend q k ustart ulen first0 seenat
  do read_file
  ; keep this file's text and directory where nested uses cannot disturb them
  fstart = nkeep
  walk q from 0 to #FIN { KEEP[nkeep + q] = FIN[q] }
  flen = #FIN
  nkeep += flen
  dstart = nkeep
  walk q from 0 to #UDIR { KEEP[nkeep + q] = UDIR[q] }
  dlen = #UDIR
  nkeep += dlen
  lstart = 0
  first0 = 1
  walk {
    close when lstart > flen
    lend = lstart
    walk { close when lend >= flen  close when KEEP[fstart + lend] == 10  lend += 1 }
    when first0 == 0 { SRC[nsrc] = 10  nsrc += 1 }
    first0 = 0
    ; a line `use "file"`?
    q = lstart
    walk { close when q >= lend  close when KEEP[fstart + q] != 32 and KEEP[fstart + q] != 9  q += 1 }
    isuse = 0
    when q + 3 < lend and KEEP[fstart + q] == 117 and KEEP[fstart + q + 1] == 115 and KEEP[fstart + q + 2] == 101 {
      k = q + 3
      when KEEP[fstart + k] == 32 or KEEP[fstart + k] == 9 {
        walk { close when k >= lend  close when KEEP[fstart + k] != 32 and KEEP[fstart + k] != 9  k += 1 }
        when k < lend and KEEP[fstart + k] == 34 {
          ustart = k + 1
          k = ustart
          walk { close when k >= lend  close when KEEP[fstart + k] == 34  k += 1 }
          when k < lend and k > ustart {
            ulen = k - ustart
            k += 1
            walk { close when k >= lend  close when KEEP[fstart + k] != 32 and KEEP[fstart + k] != 9  k += 1 }
            when k == lend or KEEP[fstart + k] == 59 { isuse = 1 }
          }
        }
      }
    }
    when isuse == 0 {
      walk q from lstart to lend { SRC[nsrc] = KEEP[fstart + q]  nsrc += 1 }
    } else {
      ; the path: this file's directory, then the name, made plain (no "." or "x/..")
      make UPATH dlen + ulen + 2
      walk q from 0 to dlen { UPATH[q] = KEEP[dstart + q] }
      k = dlen
      when dlen > 0 { UPATH[k] = 47  k += 1 }
      walk q from 0 to ulen { UPATH[k + q] = KEEP[fstart + ustart + q] }
      k += ulen
      upn = k
      do normalize
      ; passed through already, on the way here?
      already = 0
      q = 0
      walk {
        close when q >= nseen
        sl = 0
        walk { close when SEENB[q + sl] == 0  sl += 1 }
        when sl == upn {
          same = 1
          walk k from 0 to sl { when SEENB[q + k] != PN[k] { same = 0  close } }
          when same == 1 { already = 1 }
        }
        q += sl + 1
      }
      when already == 0 {
        make UPATH upn + 1
        walk q from 0 to upn { UPATH[q] = PN[q]  SEENB[nseen + q] = PN[q] }
        UPATH[upn] = 0
        SEENB[nseen + upn] = 0
        seenat = nseen
        nseen += upn + 1
        k = 0
        walk q from 0 to upn { when PN[q] == 47 { k = q } }
        make UDIR k
        walk q from 0 to k { UDIR[q] = PN[q] }
        do expand
        nseen = seenat
      }
    }
    lstart = lend + 1
  }
}


act normalize {  ; UPATH[0 .. upn) made plain into PN[0 .. upn): "a/./b" -> "a/b", "a/x/../b" -> "a/b"
  shares upn
  local q k seg root
  make PN upn + 1
  k = 0
  root = 0
  when upn > 0 and UPATH[0] == 47 { PN[0] = 47  k = 1  root = 1 }
  q = 0
  walk {
    close when q >= upn
    seg = q
    walk { close when q >= upn  close when UPATH[q] == 47  q += 1 }
    ; UPATH[seg .. q) is one part
    when q - seg == 1 and UPATH[seg] == 46 { } else when q - seg == 2 and UPATH[seg] == 46 and UPATH[seg + 1] == 46 and k > root and not (k - root >= 2 and PN[k - 1] == 46 and PN[k - 2] == 46 and (k - root == 2 or PN[k - 3] == 47)) {
      ; back over the last part
      walk { close when k == root  k -= 1  close when k == root  close when PN[k] == 47 }
    } else when q - seg == 2 and UPATH[seg] == 46 and UPATH[seg + 1] == 46 and root == 1 and k == 1 {
    } else when q > seg {
      when k > root { PN[k] = 47  k += 1 }
      walk j from seg to q { PN[k] = UPATH[j]  k += 1 }
    }
    q += 1
  }
  when k == 0 { PN[0] = 46  k = 1 }
  upn = k
}

; ---- tokens ----
act lex {
  shares hc hv ibn nkw nt sym
  local q c line0 st k
  make TK #SRC + 2
  make TV #SRC + 2
  make TLINE #SRC + 2
  make STRB #SRC + 2
  make STO #SRC + 2
  make STL #SRC + 2
  nt = 0
  nstr = 0
  nstrb = 0
  line0 = 1
  q = 0
  walk {
    close when q >= #SRC
    c = SRC[q]
    when c == 10 { line0 += 1  q += 1  next }
    when c == 32 or c == 9 or c == 13 or c == 11 or c == 12 { q += 1  next }
    when c == 59 { walk { close when q >= #SRC  close when SRC[q] == 10  q += 1 }  next }
    TLINE[nt] = line0
    when c == 34 {
      ; text in quotes, with \n \t \r \0 \\ \" \xHH
      STO[nstr] = nstrb
      q += 1
      walk {
        when q >= #SRC or SRC[q] == 10 { say "line ", line0, ": cannot read a text\n"  end 1 }
        close when SRC[q] == 34
        when SRC[q] == 92 {
          k = SRC[q + 1]
          when k == 120 {
            hc = SRC[q + 2]  do hexval  hi4 = hv
            hc = SRC[q + 3]  do hexval
            STRB[nstrb] = hi4 * 16 + hv
            q += 4
          } else {
            when k == 110 { STRB[nstrb] = 10 } else when k == 116 { STRB[nstrb] = 9 } else when k == 114 { STRB[nstrb] = 13 }
            else when k == 48 { STRB[nstrb] = 0 } else { STRB[nstrb] = k }
            q += 2
          }
        } else {
          STRB[nstrb] = SRC[q]
          q += 1
        }
        nstrb += 1
      }
      q += 1
      STL[nstr] = nstrb - STO[nstr]
      TK[nt] = 1
      TV[nt] = nstr
      nstr += 1
      nt += 1
      next
    }
    when c >= 48 and c <= 57 {
      v = 0
      when c == 48 and q + 2 < #SRC and SRC[q + 1] == 120 {
        hc = SRC[q + 2]
        do hexval
        when hv < 16 {
          q += 2
          walk { close when q >= #SRC  hc = SRC[q]  do hexval  close when hv == 16  v = v * 16 + hv  q += 1 }
          TK[nt] = 2  TV[nt] = v  nt += 1
          next
        }
      }
      walk { close when q >= #SRC  close when SRC[q] < 48 or SRC[q] > 57  v = v * 10 + SRC[q] - 48  q += 1 }
      TK[nt] = 2  TV[nt] = v  nt += 1
      next
    }
    when c == 95 or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) {
      st = q
      walk {
        close when q >= #SRC
        c = SRC[q]
        close when not (c == 95 or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 48 and c <= 57))
        q += 1
      }
      walk k from st to q { IB[k - st] = SRC[k] }
      ibn = q - st
      do intern
      when sym < nkw { TK[nt] = 4 } else { TK[nt] = 3 }
      TV[nt] = sym
      nt += 1
      next
    }
    ; signs: the longest first
    k = 0
    c1 = 0
    c2 = 0
    when q + 1 < #SRC { c1 = SRC[q + 1] }
    when q + 2 < #SRC { c2 = SRC[q + 2] }
    when c == 62 and c1 == 62 and c2 == 62 { k = 11  q += 3 }
    else when c == 60 and c1 == 60 { k = 9  q += 2 }
    else when c == 62 and c1 == 62 { k = 10  q += 2 }
    else when c == 61 and c1 == 61 { k = 21  q += 2 }
    else when c == 33 and c1 == 61 { k = 22  q += 2 }
    else when c == 60 and c1 == 61 { k = 24  q += 2 }
    else when c == 62 and c1 == 61 { k = 26  q += 2 }
    else when c == 43 and c1 == 61 { k = 31  q += 2 }
    else when c == 45 and c1 == 61 { k = 32  q += 2 }
    else {
      q += 1
      when c == 43 { k = 1 } else when c == 45 { k = 2 } else when c == 42 { k = 3 } else when c == 47 { k = 4 }
      else when c == 37 { k = 5 } else when c == 38 { k = 6 } else when c == 124 { k = 7 } else when c == 94 { k = 8 }
      else when c == 60 { k = 23 } else when c == 62 { k = 25 } else when c == 61 { k = 30 } else when c == 126 { k = 40 }
      else when c == 40 { k = 41 } else when c == 41 { k = 42 } else when c == 91 { k = 43 } else when c == 93 { k = 44 }
      else when c == 123 { k = 45 } else when c == 125 { k = 46 } else when c == 44 { k = 47 } else when c == 46 { k = 48 }
      else when c == 35 { k = 49 } else when c == 64 { k = 50 }
      else { say "line ", line0, ": cannot read that\n"  end 1 }
    }
    TK[nt] = 5  TV[nt] = k  nt += 1
  }
  TK[nt] = 6
  TLINE[nt] = line0
  nt += 1
}

act hexval {
  shares hc hv
  hv = 16
  when hc >= 48 and hc <= 57 { hv = hc - 48 }
  when hc >= 97 and hc <= 102 { hv = hc - 87 }
  when hc >= 65 and hc <= 70 { hv = hc - 55 }
}

; the keywords are the first names: their number is their keyword
act keywords {
  shares ibn nkw nsym
  text KWT "whole act walk from to by when else close next take make give say do end swap hex arg and or not args path secret list name random merge meet reach listen for pass hear part text raw local runnable shares drop run start wait pause dir view sys call "
  st0 = 0
  walk q from 0 to #KWT {
    when KWT[q] == 32 {
      walk k from st0 to q { IB[k - st0] = KWT[k] }
      ibn = q - st0
      do intern
      st0 = q + 1
    }
  }
  nkw = nsym
}
