"""Compare raw .ext/.res.ext capacitance and generate a sensitivity deck.

The generated deck is NOT corrected PEX. It preserves the RC resistors and
MOS devices, but scales each collapsed capacitor pair to the matching flat
C-only deck total. This isolates sensitivity to capacitance accounting.
Run from phase4/ after extracting both decks with the same Magic version.
"""
from collections import defaultdict
from pathlib import Path
import re
import shlex

work = Path('rc_work')
base = work / 'full_adder_flat_legacy_c.spice'
rc = work / 'full_adder_legacy_rc.spice'
out = work / 'full_adder_rc_cap_matched_diagnostic.spice'


def raw_nodes(path, keyword):
    result = defaultdict(float)
    for line in path.read_text().splitlines():
        if line.startswith(keyword + ' '):
            f = shlex.split(line)
            # These saved decks' scale and exported SPICE values establish
            # that the numeric node values here represent fF.
            result[f[1].lower().split('.')[0]] += float(f[3])
    return result


original = raw_nodes(work / 'full_adder_flat.ext', 'node')
split = raw_nodes(work / 'full_adder_flat.res.ext', 'rnode')
print('Raw substrate capacitance by logical node (fF):')
for n in ('npci', 'np_npci', 'nci_npci', 'p', 'nab', 'ci', 's'):
    print(f'  {n:10} .ext={original[n]:8.3f} .res.ext={split[n]:8.3f}')

parent = {}


def root(n):
    n = n.lower()
    parent.setdefault(n, n)
    if parent[n] != n:
        parent[n] = root(parent[n])
    return parent[n]


lines = rc.read_text().splitlines()
for line in lines:
    f = line.split()
    if f and re.fullmatch(r'R\d+', f[0], re.I):
        parent[root(f[1])] = root(f[2])


def cap(line):
    f = line.split()
    if not f or not re.fullmatch(r'C\d+', f[0], re.I):
        return None
    match = re.fullmatch(r'([\d.eE+-]+)fF?', f[3], re.I)
    if not match:
        raise ValueError(line)
    return f, tuple(sorted((root(f[1]), root(f[2])))), float(match[1])


def totals(lines):
    values = defaultdict(float)
    for line in lines:
        c = cap(line)
        if c is not None:
            _, pair, value = c
            values[pair] += value
    return values


expected, actual = totals(base.read_text().splitlines()), totals(lines)
missing = {p: v for p, v in expected.items() if p[0] != p[1] and v > 0 and actual[p] == 0}
if missing:
    raise ValueError(f'Cannot preserve baseline capacitance for missing pairs: {missing}')

diagnostic = ['* DIAGNOSTIC ONLY: C-only pair totals, RC resistor topology; not validated PEX.']
changed = 0
for line in lines:
    c = cap(line)
    if c is not None:
        f, pair, value = c
        if pair[0] != pair[1] and actual[pair] > 0:
            target = expected[pair]
            revised = value * target / actual[pair]
            if abs(revised - value) > 1e-8:
                changed += 1
                line = ' '.join(f[:3] + [f'{revised:.10g}f'])
    diagnostic.append(line)

verified = totals(diagnostic)
for pair in set(expected) | set(verified):
    if pair[0] != pair[1] and abs(verified[pair] - expected[pair]) > 1e-5:
        raise ValueError(f'Pair total mismatch: {pair}')
out.write_text('\n'.join(diagnostic) + '\n')
print(f'Generated {out}: {changed} scaled capacitors; all distinct collapsed pairs match flat C-only totals.')
