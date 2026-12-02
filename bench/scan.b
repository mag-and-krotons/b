; scan: a file a byte at a time: its lines, its words (runs of anything but space, tab, newline), FNV-1a of it all
whole M u8
take M from arg 1
lines = 0
words = 0
inw = 0
h = 1469598103934665603
walk i from 0 to #M {
  c = M[i]
  h = (h ^ c) * 1099511628211
  when c == 10 { lines += 1 }
  when c == 32 or c == 10 or c == 9 { inw = 0 } else {
    when inw == 0 { words += 1  inw = 1 }
  }
}
say lines, " ", words, " ", hex h 16, "\n"
