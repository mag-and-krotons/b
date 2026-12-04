; once: a file used again, directly or through another, is taken once: its acts and wholes are the program's
use "../band.b"
use "../band.b"
use "../know.b"
z0 = 1  z1 = 0  z2 = 0  z3 = 0
k = 0
walk { do bturn  k += 1  close when z0 == 1 and z1 == 0 and z2 == 0 and z3 == 0 }
say "band.b used three times, taken once: the twist home after ", k, " turns\n"
