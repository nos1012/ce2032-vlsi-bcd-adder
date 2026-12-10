"""Eight NAND stages of four ripple full adders; ideal LE and saved SPICE.

Width-only sensitivity test: generated deck retains baseline local/wire PEX.
It is not an extracted optimized layout. Run from phase4/.
"""
from pathlib import Path
import math
import re

g, p = 4/3, 2
pin_proxy_ff = 2.3511
h = 20 / pin_proxy_ff
n = 8
# U5 drives U9, plus U6 and U7. U9 drives next U5, plus next U7.
off = [2, 1, 2, 1, 2, 1, 2, 0]
branch = 3**4 * 2**3
f = (g**n * branch * h)**(1/n)


def delay(sizes, extra):
    return g * sum(((sizes[i+1] if i+1 < n else h) + extra[i]) / sizes[i]
                   for i in range(n)) + n*p


# Minimize fixed-offpath delay by cyclic coordinate descent. First input
# capacitance is fixed; minimum transistor width is the baseline width.
sizes = [1.] * n
for iteration in range(10000):
    previous = sizes[:]
    for i in range(1, n):
        downstream = sizes[i+1] if i+1 < n else h
        sizes[i] = max(1., math.sqrt(sizes[i-1] * (downstream + off[i])))
    if max(abs(a-b) for a, b in zip(sizes, previous)) < 1e-10:
        break
else:
    raise RuntimeError('Sizing iteration did not converge')

baseline = delay([1.]*n, off)
sum_sized = delay([1.]*n, [7/3+1 if i%2==0 else off[i] for i in range(n)])
optimized = delay(sizes, off)
print(f'G={g**n:.6f} B={branch} H={h:.6f} F={g**n*branch*h:.6f} fhat={f:.6f}')
print(f'Ideal constant-B equal-effort D={n*f+n*p:.6f} (different scaling assumptions)')
print(f'Fixed-offpath D baseline={baseline:.6f}; sum-sized={sum_sized:.6f}; carry-sized={optimized:.6f}')
print('Carry-stage widths (um):', ', '.join(f'{3*x:.3f}' for x in sizes))


def measured(path, key):
    return float(re.search(rf'(?m)^{key}\s*=\s*([\d.eE+-]+)', Path(path).read_text())[1])*1e9


for key in ('carry_rise', 'carry_fall', 'sum_rise', 'sum_fall'):
    b = measured('results/carry_chain_4bit.log', key)
    s = measured('results/carry_chain_4bit_sized.log', key)
    print(f'{key}: baseline={b:.6f} ns sum-sized={s:.6f} ns change={(s/b-1)*100:+.2f}%')
    trial = Path('results/carry_chain_4bit_width_trial.log')
    if trial.exists():
        t = measured(trial, key)
        print(f'  width-only trial={t:.6f} ns change={(t/b-1)*100:+.2f}%')

# Build unique PEX hierarchy per bit; only U5/U9 widths are changed.
# Retain extracted caps and device areas/perimeters: exploratory sensitivity.
source = Path('../phase2/full_adder_pex.spice').read_text()
gate = re.search(r'(?ims)^\.subckt nand2_euler\b.*?^\.ends\s*$', source).group()
top = re.search(r'(?ims)^\.subckt full_adder\b.*?^\.ends\s*$', source).group()
variants = []
for bit in range(4):
    child = re.sub(r'(?i)^(\.subckt )full_adder\b', rf'\1full_adder_bit{bit}', top)
    for position, stage in enumerate((4, 8)):
        name = f'nand2_b{bit}_u{stage+1}'
        width = 3*sizes[2*bit+position]
        variant = re.sub(r'(?i)^(\.subckt )nand2_euler\b', rf'\1{name}', gate)
        variant, count = re.subn(r'(?i)\bw=3u\b', f'w={width:.6f}u', variant)
        assert count == 4
        variants.append(variant)
        child, count = re.subn(rf'(?im)^(Xnand2_euler_{stage}\s+.*\s)nand2_euler\s*$', rf'\1{name}', child)
        assert count == 1
    variants.append(child)

deck = Path('rc_work/carry_chain_width_trial.spice')
deck.write_text('* WIDTH-ONLY SENSITIVITY (original PEX capacitance retained)\n.global Vdd Gnd\n'+gate+'\n\n'+'\n\n'.join(variants)+'\n')
print(f'Generated {deck}')
