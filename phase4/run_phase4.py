#!/usr/bin/env python3
"""Run Phase IV on Ubuntu from the Phase II C-PEX and Phase IV Magic layout."""
import argparse
import math
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile


HERE = Path(__file__).resolve().parent
CELL = 'full_adder_sized_trial_v2'
CHAIN_CASES = ('carry_chain_4bit', 'carry_chain_4bit_sized', 'carry_chain_4bit_width_trial')
LEAF_CASES = ('ci_sum_pex', 'ci_sum_sized_layout')
CALIBRATION = ('calibrate_gate_cap', 'calibrate_reference')


def run(command, cwd, log, stdin=None):
    print(f'  {log.name}', flush=True)
    with log.open('w', encoding='utf-8') as output:
        result = subprocess.run(command, cwd=cwd, input=stdin, text=True,
                                stdout=output, stderr=subprocess.STDOUT, timeout=300)
    if result.returncode:
        raise ValueError(f'{command[0]} exited with code {result.returncode}. See {log}')
    return log.read_text(encoding='utf-8', errors='replace')


def measurement(log, name):
    match = re.search(rf'(?mi)^{re.escape(name)}\s*=\s*([\d.eE+-]+)', log)
    if not match or not math.isfinite(value := float(match[1])):
        raise ValueError(f'Missing or invalid measurement {name}')
    return value


def logic(log, name, expected):
    voltage = measurement(log, name)
    if not (-0.5 <= voltage <= 0.5 if expected == 0 else 4.5 <= voltage <= 5.5):
        raise ValueError(f'{name}: expected logic {expected}, measured {voltage:g} V')


def measure_delays(log, keys):
    values = [measurement(log, key) * 1e9 for key in keys]
    if any(delay <= 0 or not math.isfinite(delay) for delay in values):
        raise ValueError(f'Invalid delay for {keys}: {values} ns')
    return values


def main(baseline_pex=HERE.parent / 'phase2/full_adder_pex.spice'):
    tools = {name: shutil.which(name) for name in ('magic', 'ngspice')}
    tools['netgen'] = shutil.which('netgen-lvs') or shutil.which('netgen')
    missing = [name for name, executable in tools.items() if not executable]
    if missing:
        raise ValueError('Missing tools in PATH: ' + ', '.join(missing))

    runs = HERE / 'runs'
    runs.mkdir(exist_ok=True)
    workspace = Path(tempfile.mkdtemp(prefix='run-', dir=runs))
    phase = workspace / 'phase4'
    results = phase / 'results'
    layout = phase / 'rc_work'
    phase2 = workspace / 'phase2'
    for directory in (results, layout, phase2):
        directory.mkdir(parents=True)
    print(f'Phase IV output: {results}', flush=True)

    shutil.copyfile(baseline_pex, phase2 / 'full_adder_pex.spice')
    for name in (CELL + '.mag', 'nand2_euler.mag', 'nand2_u6_trial.mag',
                 'nand2_u8_trial.mag', 'full_adder_sized_ref.spice'):
        shutil.copyfile(HERE / 'rc_work' / name, layout / name)
    decks = [f'{case}{"_tb" if case not in CALIBRATION else ""}.cir'
             for case in (*LEAF_CASES, *CHAIN_CASES, *CALIBRATION)]
    for name in (*decks, 'sized_layout_truth_cpex.cir', 'compare_logical_effort.py',
                 'carry_chain_analysis.py'):
        shutil.copyfile(HERE / name, phase / name)

    commands = f'''path search +.
load {CELL}
magic::drc check
magic::drc catchup
magic::drc count total
extract style lambda=0.5
extract all
ext2spice lvs
ext2spice -o {CELL}.spice
ext2spice lvs no
ext2spice cthresh 0
ext2spice rthresh 0
ext2spice -o {CELL}_pex.spice
quit -noprompt
'''
    drc = run([tools['magic'], '-dnull', '-noc', '-T', 'scmos'], layout,
              results / 'magic.log', commands)
    if re.findall(r'Total DRC errors found:\s*(\d+)', drc) != ['0']:
        raise ValueError(f'Expected a clean DRC result in {results / "magic.log"}')
    for name in (CELL + '.spice', CELL + '_pex.spice'):
        if not (layout / name).is_file() or (layout / name).stat().st_size == 0:
            raise ValueError(f'Magic did not produce {name}')

    # Match the empty setup argument in sized_lvs.tcl. Giving Netgen a real
    # but empty setup file disables its default MOS source/drain permutation.
    lvs = run([tools['netgen'], '-batch', 'lvs', 'full_adder_sized_ref.spice FULL_ADDER',
               f'{CELL}.spice {CELL}', '', 'lvs_compare.out'], layout, results / 'lvs.log')
    if not re.search(r'Circuits match uniquely', lvs, re.I) or re.search(r'property errors were found|do not match', lvs, re.I):
        raise ValueError(f'LVS did not report a clean match. See {results / "lvs.log"}')

    def simulate(case):
        deck = case if case in CALIBRATION or case == 'sized_layout_truth_cpex' else f'{case}_tb'
        return run([tools['ngspice'], '-b', f'{deck}.cir'], phase, results / f'{case}.log')

    truth = simulate('sized_layout_truth_cpex')
    for vector in range(8):
        total = bin(vector).count('1')
        logic(truth, f's{vector:03b}', total % 2)
        logic(truth, f'co{vector:03b}', total // 2)

    baseline, sized = [measure_delays(simulate(case), ('tpdf_s', 'tpdr_s')) for case in LEAF_CASES]
    if any(s >= b for b, s in zip(baseline, sized)):
        raise ValueError('Sized C-PEX did not improve both CI-to-S transitions')
    for case in CALIBRATION:
        simulate(case)
    run([sys.executable, 'compare_logical_effort.py'], phase, results / 'logical_effort.log')

    chain = []
    for case in CHAIN_CASES:
        if case.endswith('width_trial'):
            run([sys.executable, 'carry_chain_analysis.py'], phase, results / 'carry_sizing.log')
        measurements = simulate(case)
        for name, expected in (('co_high', 1), ('co_low', 0), ('sum_high', 1), ('sum_low', 0)):
            logic(measurements, name, expected)
        chain.append(measure_delays(measurements, ('carry_rise', 'carry_fall', 'sum_rise', 'sum_fall')))
    run([sys.executable, 'carry_chain_analysis.py'], phase, results / 'carry_sizing.log')

    summary = ['Phase IV PASS: DRC 0, LVS match, sized full adder truth table 8/8.',
               f'CI-to-S C-PEX fall/rise (ns): {baseline[0]:.4f}/{baseline[1]:.4f} -> {sized[0]:.4f}/{sized[1]:.4f}',
               'Four-bit delay (ns), in order CO rise/fall and S3 rise/fall:']
    summary.extend(f'  {name}: ' + ' / '.join(f'{x:.4f}' for x in row)
                   for name, row in zip(('Baseline C-PEX', 'Sized C-PEX', 'Carry width-only trial'), chain))
    summary.append('Primary timing results use C-PEX. Legacy RC and carry width-only results are diagnostic.')
    report = '\n'.join(summary) + '\n'
    (results / 'summary.txt').write_text(report, encoding='utf-8')
    print(report, end='')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--baseline-pex', type=Path, default=HERE.parent / 'phase2/full_adder_pex.spice',
                        help='C-PEX baseline from Phase II')
    args = parser.parse_args()
    try:
        main(args.baseline_pex.resolve())
    except (OSError, ValueError, subprocess.TimeoutExpired) as error:
        print(f'Phase IV FAIL: {error}', file=sys.stderr)
        sys.exit(1)
