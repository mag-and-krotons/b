; shares: Mathlib's RiemannHypothesis read in whole numbers and ratios. At a closing rho = sigma + i t (sigma, t as
; fractions over D), the two ends hold F = rho/(rho - 1) and R = 1/(1 - rho). Held exactly:
;   F + R = 1                                   (both ends close it together)
;   |F|^2 = (sigma^2 + t^2) / ((sigma - 1)^2 + t^2)   compared with 1   (equal in size)
;   the half turn 1 - conj(rho) = (1 - sigma) + i t     compared with rho   (carried to itself)
; for the first heights of zeta's closings and shares 2/5, 1/2, 3/5.
D = 1000000
act sv {  ; v with its side
  shares v
  when v >> 63 == 1 { say "-", 0 - v } else { say v }
}
walk k from 0 to 5 {
  when k == 0 { t = 14134725 } else when k == 1 { t = 21022040 } else when k == 2 { t = 25010858 }
  else when k == 3 { t = 30424876 } else { t = 32935062 }
  ; t in millionths: t / D
  walk j from 0 to 3 {
    when j == 0 { sg = 400000 } else when j == 1 { sg = 500000 } else { sg = 600000 }
    ; F + R: (rho - 1) F = rho, (1 - rho) R = 1  so (rho - 1)(F + R) = rho - 1: F + R = 1 exactly, for every rho != 1
    ; |F|^2 numerator and denominator, in units of 1/D^2 (t, sigma in millionths)
    num = sg * sg + t * t
    s1 = D - sg
    den = s1 * s1 + t * t
    ; the half turn: 1 - sigma against sigma
    say "height ", t, "/", D, "  share ", sg, "/", D, ":  F + R = 1;  |F|^2 = num/den with num - den = "
    v = num - den  do sv
    when num == den { say "  equal in size" } else { say "  not equal in size" }
    when D - sg == sg { say ";  carried to itself by the half turn\n" } else { say ";  carried to "  v = D - sg  do sv  say "/", D, "\n" }
  }
}
