"""Make a matched RC-off simulation netlist with unchanged extracted capacitors."""
from pathlib import Path

src = Path('rc_work/full_adder_legacy_rc.spice')
out = []
for line in src.read_text().splitlines():
    parts = line.split()
    if parts and parts[0].lower().startswith('r'):
        if len(parts) != 4:
            raise ValueError(line)
        line = ' '.join(parts[:3] + ['0.01'])
    out.append(line)
Path('rc_work/full_adder_legacy_rshort.spice').write_text('\n'.join(out) + '\n')
tb = Path('ci_sum_rc_tb.cir').read_text()
tb = tb.replace('full_adder_legacy_rc.spice', 'full_adder_legacy_rshort.spice')
tb = tb.replace('ci_sum_rc.dat', 'ci_sum_rshort.dat')
Path('ci_sum_rshort_tb.cir').write_text(tb)
