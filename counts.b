; counts: the kernel's counts (SPEC section 2) as an act, for a node checking what it receives: the method of count.b
; (each order the one before refined by one symbol), with its names kept to itself.
;   do count_text: CS (a text) -> CO[0 .. cpos) (the .cnt file), cname (the source's name)
whole CS u8
whole CP u32
whole CQ u32
whole CG u32
whole CH u32
whole CN u32
whole CTK u64
whole CTO u32
whole CTS u8
whole CTC u32
whole CO u8

act count_text {
  shares cname cpos
  c_n = #CS
  make CP c_n + 1
  make CQ c_n + 1
  make CG c_n + 1
  make CH c_n + 1
  make CN c_n + 257
  make CTK c_n + 1
  make CTO c_n + 2
  make CTS c_n + 1
  make CTC c_n + 1
  make CO 112 + 6 * (17 * c_n + 24)
  CO.8[0] = 0x0031544e554f4342
  CO.4[8] = 6
  cpos = 112
  cname = 1469598103934665603
  c_groups = 1
  walk c_a from 0 to 6 {
  c_L = 0
  when c_n > c_a { c_L = c_n - c_a }
  walk c_c from 0 to 257 { CN[c_c] = 0 }
  walk c_p from 0 to c_L { CN[CS[c_p + c_a] + 1] += 1 }
  walk c_c from 1 to 257 { CN[c_c] += CN[c_c - 1] }
  walk c_p from 0 to c_L { c_x = CS[c_p + c_a]  CQ[CN[c_x]] = c_p  CN[c_x] += 1 }
  walk c_c from 0 to c_groups + 1 { CN[c_c] = 0 }
  walk c_i from 0 to c_L { CN[CG[CQ[c_i]] + 1] += 1 }
  walk c_c from 1 to c_groups + 1 { CN[c_c] += CN[c_c - 1] }
  walk c_i from 0 to c_L { c_p = CQ[c_i]  c_g = CG[c_p]  CP[CN[c_g]] = c_p  CN[c_g] += 1 }
  c_nk = 0
  c_m = 0
  c_lg = 0
  c_lx = 0
  walk c_i from 0 to c_L {
  c_p = CP[c_i]
  c_g = CG[c_p]
  c_x = CS[c_p + c_a]
  when c_i == 0 or c_g != c_lg {
  c_k = c_a << 56
  walk c_d from 1 to c_a + 1 { c_k = c_k | (CS[c_p + c_a - c_d] << (8 * (c_d - 1))) }
  CTK[c_nk] = c_k
  CTO[c_nk] = c_m
  c_nk += 1
  CTS[c_m] = c_x
  CTC[c_m] = 0
  c_m += 1
  } else when c_x != c_lx {
  CTS[c_m] = c_x
  CTC[c_m] = 0
  c_m += 1
  }
  CTC[c_m - 1] += 1
  CH[c_p] = c_m - 1
  c_lg = c_g
  c_lx = c_x
  }
  CTO[c_nk] = c_m
  swap CG CH
  c_groups = c_m
  CO.8[16 + 16 * c_a] = c_nk
  CO.8[24 + 16 * c_a] = c_m
  c_kp = cpos
  walk c_j from 0 to c_nk { CO.8[cpos] = CTK[c_j]  cpos += 8 }
  c_cp = cpos
  walk c_j from 0 to c_m { CO.4[cpos] = CTC[c_j]  cpos += 4 }
  c_op = cpos
  walk c_j from 0 to c_nk + 1 { CO.4[cpos] = CTO[c_j]  cpos += 4 }
  c_sp = cpos
  walk c_j from 0 to c_m { CO[cpos] = CTS[c_j]  cpos += 1 }
  cpos += (8 - (cpos - c_kp) % 8) % 8
  walk c_j from 16 + 16 * c_a to 32 + 16 * c_a { cname = (cname ^ CO[c_j]) * 1099511628211 }
  walk c_j from c_kp to c_cp { cname = (cname ^ CO[c_j]) * 1099511628211 }
  walk c_j from c_op to c_sp { cname = (cname ^ CO[c_j]) * 1099511628211 }
  walk c_j from c_sp to c_sp + c_m { cname = (cname ^ CO[c_j]) * 1099511628211 }
  walk c_j from c_cp to c_op { cname = (cname ^ CO[c_j]) * 1099511628211 }
  }
}
