"""Offline Phase IV analysis; uses saved SPICE results, never runs ngspice.

Run from phase4. Estimates stage effort using actual extracted capacitors
(endpoint charge, not a transient Miller-capacitance calculation). Audits
same-layout RC vs C-only extraction after collapsing resistor-connected nets.
"""
from collections import defaultdict
from pathlib import Path
import csv
import re


def capacitors(path):
    """Expand the simple hierarchical Magic SPICE decks used here."""
    cells = {}
    for line in Path(path).read_text().splitlines():
        fields = line.lower().split()
        if not fields:
            continue
        if fields[0] == '.subckt':
            name, pins = fields[1], fields[2:]
            cells[name] = (pins, [])
        elif fields[0] in ('.ends', '.end'):
            continue
        elif re.fullmatch(r'[cx]\w+', fields[0]) and cells:
            cells[name][1].append(fields)

    def expand(cell, mapping, prefix):
        _, lines = cells[cell]

        def node(n):
            return mapping.get(n, n if n in ('0', 'gnd', 'vdd') else prefix + n)

        for f in lines:
            if f[0].startswith('c'):
                value = re.fullmatch(r'([\d.e+-]+)ff?', f[3])
                if not value:
                    raise ValueError(f'Expected fF capacitor: {f}')
                yield node(f[1]), node(f[2]), float(value[1])
            else:
                child = f[-1]
                pins = cells[child][0]
                assert len(pins) == len(f[1:-1]), f
                yield from expand(child, dict(zip(pins, map(node, f[1:-1]))), prefix + f[0] + '/')

    top = list(cells)[-1]
    return list(expand(top, {pin: pin for pin in cells[top][0]}, ''))


def reference(name):
    data = Path('results/calibrate_reference.log').read_text()
    return float(re.search(rf'(?m)^{name}\s*=\s*([\d.eE+-]+)', data)[1]) * 1e9


# Endpoint voltage changes, normalized to CI rising; off-path U7 is static.
# Unknown transistor stack nodes are approximated as static.
delta = {'ci': 1, 'npci': -1, 'np_npci': 1, 's': -1, 'co': 1}
slopes = {p: (reference(p+'40') - reference(p+'10')) / 30 for p in ('fall', 'rise')}


def charge_load(caps, output):
    static = effective = 0.0
    for a, b, c in caps:
        if output == b:
            a, b = b, a
        if a == output:
            static += c
            effective += c * (1 - delta.get(b, 0) / delta[output])
    return static, effective


def measure_log(path, key):
    return float(re.search(rf'(?m)^{key}\s*=\s*([\d.eE+-]+)', Path(path).read_text())[1]) * 1e9


def stage_analysis(label, path, sizes, log):
    caps = capacitors(path)
    loads = []
    print(f'\n{label}: extracted capacitance, fF')
    for output, size in zip(('npci', 'np_npci', 's'), sizes):
        static, effective = charge_load(caps, output)
        if output == 's':
            static += 20
            effective += 20
        loads.append((output, size, effective))
        print(f'  {output:8}: grounded proxy={static:8.3f}, endpoint charge={effective:8.3f}')
    for polarity, key in (('fall', 'tpdf_s'), ('rise', 'tpdr_s')):
        terms = []
        for output, size, load in loads:
            stage_polarity = 'fall' if delta[output] == -1 else 'rise'
            if polarity == 'rise':
                stage_polarity = 'rise' if stage_polarity == 'fall' else 'fall'
            # Extracted capacitors include local output parasitics; adding p=2
            # would count those twice. The inverter slope is only a proxy for
            # the NAND drive and assumes balanced relative strength.
            terms.append(slopes[stage_polarity] * load / size)
        predicted = sum(terms)
        measured = measure_log(log, key)
        print(f'  {polarity}: charge proxy={predicted:.6f} ns, SPICE={measured:.6f} ns, error={(predicted/measured-1)*100:+.2f}%')


def rc_audit():
    c_path = Path('rc_work/full_adder_flat_legacy_c.spice')
    r_path = Path('rc_work/full_adder_legacy_rc.spice')
    parent = {}

    def find(n):
        parent.setdefault(n, n)
        if parent[n] != n:
            parent[n] = find(parent[n])
        return parent[n]

    for line in r_path.read_text().lower().splitlines():
        f = line.split()
        if f and re.fullmatch(r'r\d+', f[0]):
            parent[find(f[1])] = find(f[2])

    # Label components with their unsplit logical names where available.
    names = {find(n): n for n in sorted(parent) if '.' not in n}

    def pairs(path):
        result = defaultdict(float)
        for a, b, c in capacitors(path):
            a, b = find(a), find(b)
            a, b = names.get(a, a), names.get(b, b)
            if a != b:
                result[tuple(sorted((a, b)))] += c
        return result

    basic, rc = pairs(c_path), pairs(r_path)
    print('\nSame flattened baseline: RC minus C-only (collapsed node pairs, fF)')
    for pair in sorted(set(basic) | set(rc), key=lambda k: abs(rc[k]-basic[k]), reverse=True)[:10]:
        print(f'  {str(pair):35} {basic[pair]:9.2f} -> {rc[pair]:9.2f} ({rc[pair]-basic[pair]:+9.2f})')


def sweep_check():
    groups = defaultdict(dict)
    with Path('results/load_sweep.csv').open() as f:
        for row in csv.DictReader(f):
            groups[row['case']][int(row['load_fF'])] = row
    print('\nEmpirical interpolation: fit at 0/40 fF, held-out 20 fF point')
    for case, rows in groups.items():
        for key in ('fall_ns', 'rise_ns'):
            predicted = (float(rows[0][key]) + float(rows[40][key])) / 2
            measured = float(rows[20][key])
            print(f'  {case:12} {key}: {predicted:.6f} vs {measured:.6f} ns ({(predicted/measured-1)*100:+.3f}%)')


def matched_extraction_check():
    paths = ['ci_sum_pex', 'ci_sum_flat_c', 'ci_sum_rshort', 'ci_sum_rc']
    flat_log = Path('results/ci_sum_flat_c.log')
    if not flat_log.exists():
        print('\nMatched flat C-only simulation not yet available.')
        return
    print('\nMatched extraction delay decomposition (ns)')
    for key in ('tpdf_s', 'tpdr_s'):
        hierarchy, flat, short, rc = [measure_log(f'results/{name}.log', key) for name in paths]
        print(f'  {key}: hierarchy={hierarchy:.6f}, flat C={flat:.6f}, RC-short={short:.6f}, RC={rc:.6f}')
        print(f'    hierarchy/flat difference={flat-hierarchy:+.6f}; flat/RC-short difference={short-flat:+.6f}; resistance increment={rc-short:+.6f}')


if __name__ == '__main__':
    stage_analysis('Baseline C-PEX', '../phase2/full_adder_pex.spice', (1, 1, 1), 'results/ci_sum_pex.log')
    stage_analysis('Sized C-PEX', 'rc_work/full_adder_sized_trial_v2_pex.spice', (1, 7/3, 16/3), 'results/ci_sum_sized_layout.log')
    rc_audit()
    sweep_check()
    matched_extraction_check()
