"""Independent inverter-calibrated, ideal LE versus C-PEX transient.

The proxy pin capacitance is measured with other terminals AC-grounded. This
ideal gate-only calculation omits extracted wiring, coupling and stack effects;
its discrepancy from SPICE is deliberately reported rather than fitted away.
"""
from pathlib import Path
import re

def value(path, name):
    text = Path(path).read_text()
    m = re.search(rf'(?m)^{name}\s*=\s*([0-9.eE+-]+)', text)
    if not m:
        raise ValueError(f'{name} absent from {path}')
    return float(m.group(1))

ref = 'results/calibrate_reference.log'
cin_gate_ff = value('results/calibrate_gate_cap.log', 'cin') * 1e15
cin_inv_ff = 0.75 * cin_gate_ff  # ideal g_NAND2 = 4/3 assumption
tau_fall_ns = (value(ref, 'fall40')-value(ref, 'fall10'))*1e9/30*cin_inv_ff
tau_rise_ns = (value(ref, 'rise40')-value(ref, 'rise10'))*1e9/30*cin_inv_ff
h = 20 / cin_gate_ff
g = 4/3
x, y = 7/3, 16/3
dbase = g*(3 + 1 + h) + 6
dsized = g*(x + 2 + y/x + h/y) + 6
print(f'pin proxy = {cin_gate_ff:.6f} fF; ideal inverter input = {cin_inv_ff:.6f} fF; H = {h:.6f}')
print(f'tau fall/rise = {tau_fall_ns:.6f}/{tau_rise_ns:.6f} ns; D base/sized = {dbase:.4f}/{dsized:.4f}')
for label, d, log in [('baseline', dbase, 'results/ci_sum_pex.log'),
                      ('sized', dsized, 'results/ci_sum_sized_layout.log')]:
    for polarity, tau, measurement in [('fall', tau_fall_ns, 'tpdf_s'),
                                       ('rise', tau_rise_ns, 'tpdr_s')]:
        pred = d*tau
        measured = value(log, measurement)*1e9
        print(f'{label} {polarity}: LE={pred:.6f} ns; SPICE={measured:.6f} ns; '
              f'error={(pred/measured-1)*100:.2f}%')
