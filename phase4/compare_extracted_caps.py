"""Compare capacitor totals from the same flat baseline layout/version.

Totals are descriptive, not proof of errors: internal-node distribution and
the distinction between coupling and substrate capacitance still matter.
"""
from pathlib import Path
import re

paths = [Path('rc_work/full_adder_flat_legacy_c.spice'),
         Path('rc_work/full_adder_legacy_rc.spice')]
for path in paths:
    to_gnd = coupling = 0.0
    count = 0
    for line in path.read_text().splitlines():
        f = line.split()
        if not f or not re.fullmatch(r'C\d+', f[0], re.I):
            continue
        match = re.fullmatch(r'([0-9.eE+-]+)([fpnum]?)(?:[fF])?', f[3], re.I)
        if not match:
            raise ValueError(f'Cannot parse {line}')
        factor = {'f': 1, 'p': 1e3, 'n': 1e6, 'u': 1e9, 'm': 1e12, '': 1e15}[match.group(2).lower()]
        cap = float(match.group(1)) * factor
        if f[1].lower() in ('gnd', '0') or f[2].lower() in ('gnd', '0'):
            to_gnd += cap
        else:
            coupling += cap
        count += 1
    print(f'{path.name}: {count} capacitors; to GND {to_gnd:.2f} fF; '
          f'other pairs {coupling:.2f} fF; sum {to_gnd+coupling:.2f} fF')
