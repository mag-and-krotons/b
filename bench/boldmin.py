"""boldmin.py FILE: in each table row of sizes ("N (bps)" cells), bold the smallest and only it."""
import re, sys
p = sys.argv[1]
out = []
for line in open(p).read().split("\n"):
    if line.startswith("| ") and re.search(r"\| \**\d+\** \(", line):
        cells = line.split(" | ")
        idx = [i for i, c in enumerate(cells) if re.match(r"^\**\d+\** \(", c)]
        for i in idx:
            cells[i] = cells[i].replace("**", "")
        m = min(idx, key=lambda i: int(cells[i].split(" ")[0]))
        n, rest = cells[m].split(" ", 1)
        cells[m] = "**%s** %s" % (n, rest)
        line = " | ".join(cells)
    out.append(line)
open(p, "w").write("\n".join(out))
