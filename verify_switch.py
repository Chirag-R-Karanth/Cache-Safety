"""Exhaustively verify ideal on/off connectivity of the six MOSFET circuit."""
import csv, itertools, sys
def reachable(edges, start):
    seen={start}
    while True:
        nxt=seen|{b for a,b in edges if a in seen}|{a for a,b in edges if b in seen}
        if nxt==seen: return seen
        seen=nxt
def value(edges,n):
    rails=reachable(edges,n)&{"VDD","GND"}
    assert len(rails)==1, (n,rails)
    return int("VDD" in rails)
rows=[]
for v,t in itertools.product((0,1),repeat=2):
    edges=[]
    if not v: edges.append(("VDD","NAND"))
    if not t: edges.append(("VDD","NAND"))
    if v: edges.append(("NAND","Nmid"))
    if t: edges.append(("Nmid","GND"))
    nand=value(edges,"NAND")
    edges.append(("HIT","GND" if nand else "VDD"))
    hit=value(edges,"HIT")
    assert hit==v&t
    rows.append((v,t,nand,hit))
w=csv.writer(sys.stdout,lineterminator="\n")
w.writerow(("valid","tag_match","nand","hit"));w.writerows(rows)
