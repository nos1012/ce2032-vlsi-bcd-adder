"""Exploratory transistor sizing on the baseline C-extracted netlist.

Only transistor widths change; original parasitics do NOT scale with geometry.
The output is not a physically extracted optimized layout.
"""
from pathlib import Path
import re

original = Path('../phase2/full_adder_pex.spice').read_text()
match = re.search(r'(?ims)^\.subckt nand2_euler\b.*?^\.ends\s*$', original)
if not match:
    raise ValueError('NAND subcircuit not found')
cell = match.group()
variants = []
for label, scale in [('u6', 2.289428485), ('u8', 5.241482788)]:
    variant = re.sub(r'(?i)(\.subckt\s+)nand2_euler\b', rf'\1nand2_{label}', cell, count=1)
    variant, n = re.subn(r'(?i)\bw=3u\b', f'w={3*scale:.6f}u', variant)
    if n != 4:
        raise ValueError(f'{label}: expected four transistor widths, got {n}')
    variants.append(variant)
netlist = original[:match.end()] + '\n\n' + '\n\n'.join(variants) + original[match.end():]
for instance, label in [('5', 'u6'), ('7', 'u8')]:
    pat = rf'(?im)^(Xnand2_euler_{instance}\s+.*\s)nand2_euler\s*$'
    netlist, n = re.subn(pat, rf'\1nand2_{label}', netlist)
    if n != 1:
        raise ValueError(f'instance {instance}: got {n} matches')
Path('sizing_experiment.spice').write_text(netlist)
tb = Path('ci_sum_pex_tb.cir').read_text()
tb = tb.replace('../phase2/full_adder_pex.spice', 'sizing_experiment.spice')
tb = tb.replace('ci_sum_pex.dat', 'ci_sum_sized.dat')
Path('ci_sum_sized_tb.cir').write_text(tb)
truth_tb = Path('../phase2/full_adder_pex_tb.cir').read_text()
truth_tb = truth_tb.replace('full_adder_pex.spice', 'sizing_experiment.spice')
Path('sizing_truth_tb.cir').write_text(truth_tb)
