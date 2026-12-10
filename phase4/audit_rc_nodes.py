"""Audit whether nodes marked FLOATING have a DC path through extracted R/MOS.

This is a connectivity audit, not a validation of extracted capacitance values.
Run from phase4: python3 audit_rc_nodes.py
"""
from pathlib import Path
import re

for path in (Path('rc_work/full_adder_legacy_rc.spice'),
             Path('rc_work/full_adder_sized_legacy_rc.spice')):
    parent = {}
    transistor_nodes = set()
    flagged = []

    def find(n):
        n = n.lower()
        parent.setdefault(n, n)
        if parent[n] != n:
            parent[n] = find(parent[n])
        return parent[n]

    def union(a, b):
        a, b = find(a), find(b)
        if a != b:
            parent[b] = a

    for line in path.read_text().splitlines():
        f = line.split()
        if not f:
            continue
        if re.match(r'^R\d+$', f[0], re.I):
            union(f[1], f[2])
        elif re.match(r'^M\d+$', f[0], re.I):
            transistor_nodes.update(n.lower() for n in f[1:5])
        elif re.match(r'^C\d+$', f[0], re.I) and '**FLOATING' in line:
            flagged.append((f[0], f[1], f[2], f[3]))

    anchors = transistor_nodes | {'a', 'b', 'ci', 's', 'co', 'vdd', 'gnd', '0'}
    roots = {find(n) for n in anchors}
    unanchored = [entry for entry in flagged if find(entry[1]) not in roots]
    total_ff = 0.0
    for _, _, _, raw in flagged:
        match = re.fullmatch(r'([0-9.eE+-]+)f[fF]?', raw)
        if not match:
            raise ValueError(f'unexpected capacitor unit: {raw}')
        total_ff += float(match.group(1))
    print(f'{path.name}: {len(flagged)} flagged capacitors; '
          f'{len(flagged)-len(unanchored)} on resistor-connected MOS/port nets; '
          f'{len(unanchored)} without such a connection; '
          f'flagged capacitances total {total_ff:.2f} fF')
    for item in unanchored:
        print('  unanchored:', *item)
