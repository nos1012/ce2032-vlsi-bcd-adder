#!/usr/bin/env python3
"""Convert the flat post-route gate netlist into a CDL/SPICE top circuit for LVS.
Power pins of every sky130 cell are tied: VPWR/VPB -> VDD, VGND -> VSS, VNB -> separate substrate net (as extracted from layout)."""
import re, sys
src, std_cdl, out = sys.argv[1:4]
txt = re.sub(r"//.*", "", open(src).read())
def nm(n):  # SPICE-safe net name
    return re.sub(r"[\\\[\]\s]", "_", n.strip()).strip("_") or n
ports = re.search(r"module\s+\w+\s*\((.*?)\);", txt, re.S).group(1)
ports = [p.strip() for p in ports.split(",")]
bus = {}
for d, rng, names in re.findall(r"\b(input|output|inout)\s*(\[\d+:\d+\])?\s*([^;]+);", txt):
    for n in [x.strip() for x in names.split(",")]:
        bus[n] = rng
top_ports = []
for p in ports:
    r = bus.get(p, "")
    if r:
        hi, lo = map(int, re.findall(r"\d+", r))
        top_ports += [nm(f"{p}[{i}]") for i in range(hi, lo - 1, -1)]
    else:
        top_ports.append(nm(p))
lines = [".SUBCKT top_bcd_adder " + " ".join(top_ports) + " VDD VSS VNB"]
inst_re = re.compile(r"(sky130_fd_sc_hd__\w+)\s+(\S+)\s*\((.*?)\);", re.S)
n = 0
for cell, inst, body in inst_re.findall(txt):
    pins = dict((a, b.strip()) for a, b in re.findall(r"\.(\w+)\s*\(([^)]*)\)", body))
    pins.update({"VPWR": "VDD", "VPB": "VDD", "VGND": "VSS", "VNB": "VNB"})
    # order of pins comes from the standard-cell .SUBCKT line
    m = re.search(r"\.SUBCKT\s+%s\s+([^\n]+(?:\n\+[^\n]+)*)" % re.escape(cell), open(std_cdl).read())
    order = re.sub(r"\n\+", " ", m.group(1)).split()
    conns = [nm(pins[o]) if o in pins else "NC_%d" % n for o in order]
    lines.append("X%s %s %s" % (nm(inst), " ".join(conns), cell)); n += 1
lines.append(".ENDS top_bcd_adder")
open(out, "w").write(open(std_cdl).read() + "\n" + "\n".join(lines) + "\n")
print("instances:", n, "ports:", len(top_ports))
