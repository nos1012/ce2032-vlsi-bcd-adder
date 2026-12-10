"""Collapse extracted resistors and omit capacitors for a topology-only LVS.

This is not a replacement for RC simulation or a resistance/property check.
"""
from pathlib import Path
import sys

src = Path(sys.argv[1] if len(sys.argv) > 1 else 'full_adder_legacy_rc.spice')
dst = Path(sys.argv[2] if len(sys.argv) > 2 else 'full_adder_rc_short.spice')
lines = src.read_text().splitlines()
parent = {}

def find(node):
    node = node.lower()
    parent.setdefault(node, node)
    if parent[node] != node:
        parent[node] = find(parent[node])
    return parent[node]

def union(a, b):
    a, b = find(a), find(b)
    if a != b:
        parent[b] = a

for line in lines:
    fields = line.split()
    if fields and fields[0][0].lower() == 'r':
        union(fields[1], fields[2])

ports = ['A', 'B', 'CI', 'S', 'CO', 'VDD', 'GND']
names = {}
for port in ports:
    root = find(port)
    if root in names:
        raise ValueError(f'Port short: {port} and {names[root]}')
    names[root] = port

def name(node):
    root = find(node)
    if root not in names:
        names[root] = 'n' + str(len(names))
    return names[root]

out = ['* Resistances shorted; capacitances removed for topology-only LVS.',
       '.subckt full_adder_rc_short ' + ' '.join(ports)]
for line in lines:
    fields = line.split()
    if fields and fields[0][0].lower() == 'm':
        if len(fields) < 6:
            raise ValueError(line)
        out.append(' '.join([fields[0]] + [name(n) for n in fields[1:5]] + fields[5:]))
    elif fields and fields[0] == '+':
        out.append(line)
out.append('.ends full_adder_rc_short')
dst.write_text('\n'.join(out) + '\n')
print(f'{src} -> {dst}; {sum(x.startswith("M") for x in out)} MOS, {len(names)} nodes')
