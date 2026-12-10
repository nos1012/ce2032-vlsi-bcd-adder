"""Run independent 0/10/20/40/80 fF C-PEX and experimental RC sweeps.

Run from phase4 with ngspice installed. The 20 fF point checks an affine fit
constructed only from 0 and 40 fF. This fit is empirical, not logical effort.
"""
from pathlib import Path
import csv
import re
import subprocess
import tempfile

templates = {
    'baseline_c': 'ci_sum_pex_tb.cir',
    'sized_c': 'ci_sum_sized_layout_tb.cir',
    'baseline_rc': 'ci_sum_rc_tb.cir',
    'sized_rc': 'ci_sum_sized_rc_tb.cir',
}
loads = [0, 10, 20, 40, 80]
rows = []
with tempfile.TemporaryDirectory(prefix='phase4_sweep_') as tmp:
    for name, template in templates.items():
        source = Path(template).read_text()
        for load in loads:
            replacement = f'CL s 0 {load}f' if load else '* CL omitted for zero external load'
            circuit, count = re.subn(r'(?m)^CL s 0 20f\s*$', replacement, source)
            if count != 1:
                raise ValueError(f'{template}: expected one CL statement')
            circuit = re.sub(r'(?m)^wrdata .*$', '', circuit)
            path = Path(tmp) / f'{name}_{load}.cir'
            path.write_text(circuit)
            proc = subprocess.run(['ngspice', '-b', str(path)], text=True,
                                  stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            if proc.returncode:
                raise RuntimeError(f'{name} {load} fF: {proc.stdout[-2000:]}')
            values = {}
            for measure in ('tpdf_s', 'tpdr_s'):
                match = re.search(rf'(?m)^{measure}\s*=\s*([\d.eE+-]+)', proc.stdout)
                if not match:
                    raise ValueError(f'{name} {load} fF: missing {measure}')
                values[measure] = float(match.group(1)) * 1e9
            rows.append([name, load, values['tpdf_s'], values['tpdr_s']])

output = Path('results/load_sweep.csv')
with output.open('w', newline='') as f:
    writer = csv.writer(f)
    writer.writerow(['case', 'load_fF', 'fall_ns', 'rise_ns'])
    writer.writerows(rows)
for name in templates:
    data = {r[1]: r for r in rows if r[0] == name}
    for i, polarity in [(2, 'fall'), (3, 'rise')]:
        prediction = (data[0][i] + data[40][i]) / 2
        measured = data[20][i]
        print(f'{name} {polarity}: 20fF predicted={prediction:.6f} ns; '
              f'measured={measured:.6f} ns; '
              f'error={(prediction/measured-1)*100:.2f}%')
print('Wrote', output)
