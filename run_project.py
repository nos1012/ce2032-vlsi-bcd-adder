#!/usr/bin/env python3
"""Run Phases I–IV on Ubuntu and save new results under project_runs/."""

import importlib.util
import math
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile


ROOT = Path(__file__).resolve().parent
RTL = ('adder_4bit.sv', 'correction_logic.sv', 'decoder_7seg.sv',
       'top_bcd_adder.sv', 'tb_top_bcd_adder.sv')
RTL_PASS = 'PASS: directed cases, all 16 decoder inputs, and 200 valid BCD combinations.'


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def run(args, cwd, log, env=None):
    with log.open('w', encoding='utf-8') as output:
        status = subprocess.run(args, cwd=cwd, env=env, stdout=output, stderr=subprocess.STDOUT)
    require(status.returncode == 0, f'{args[0]} exited with {status.returncode}. See {log}')
    return log.read_text(encoding='utf-8', errors='replace')


def read(folder, relative):
    return (folder / relative).read_text(encoding='utf-8', errors='replace')


def copy_inputs(name, destination, files):
    for relative in files:
        target = destination / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(ROOT / name / relative, target)


def check_phase2(folder):
    require(re.findall(r'Total DRC errors found:\s*(\d+)', read(folder, 'phase2_magic.log')) == ['0', '0'],
            'Phase II DRC did not report zero errors for both layouts.')
    lvs = read(folder, 'phase2_lvs.log')
    require('Circuits match uniquely' in lvs and not re.search(r'property errors were found|do not match', lvs, re.I),
            'Phase II LVS did not report a clean match.')
    for filename in ('phase2_simulation.log', 'phase2_postlayout_simulation.log'):
        log = read(folder, filename)
        for i in range(8):
            total = bin(i).count('1')
            for signal, bit in (('s', total % 2), ('co', total // 2)):
                key = f'{signal}{i:03b}'
                value = re.search(rf'(?m)^{key}\s*=\s*([\d.eE+-]+)', log)
                require(value is not None and abs(float(value[1]) - 5 * bit) <= 0.5,
                        f'{filename}: invalid {key}')


def check_phase3(folder):
    for ext in ('gds', 'def', 'spef'):
        file = folder / f'results/top_bcd_adder.{ext}'
        require(file.is_file() and file.stat().st_size > 0, f'Missing or empty {file.name}')
    require('PNR DONE' in read(folder, 'logs/pnr.log'), 'Phase III place and route did not finish.')
    require(not read(folder, 'reports/route_drc.rpt').strip(), 'Phase III detailed routing violations.')
    require(re.search(r'Total violations:\s*0\s*$', read(folder, 'logs/drc.log'), re.M), 'Phase III KLayout DRC failed.')
    require('Congratulations! Netlists match.' in read(folder, 'logs/lvs.log'), 'Phase III KLayout LVS failed.')
    require(RTL_PASS in read(folder, 'logs/gate_level_simulation.log'), 'Phase III gate-level simulation failed.')
    require('PASS: post-route netlist, 200/200 BCD vectors correct (sum, carry, 7-seg)'
            in read(folder, 'logs/gate_level_exhaustive.log'), 'Phase III exhaustive gate-level simulation failed.')
    for kind in ('setup', 'hold'):
        # Use the detailed path slack because the worst-slack summary is rounded.
        report = read(folder, f'reports/sta_{kind}.rpt')
        slacks = re.findall(r'(?m)^\s*([+-]?[\d.]+)\s+slack\s+\(', report)
        require(slacks and all(math.isfinite(float(s)) and float(s) >= 0 for s in slacks)
                and 'VIOLATED' not in report and 'Startpoint:' in report, f'Phase III {kind} timing failed.')


def main():
    orfs = os.environ.get('ORFS')
    require(orfs and (Path(orfs) / 'flow/platforms/sky130hd').is_dir(), 'Set ORFS to your OpenROAD-flow-scripts checkout.')
    needed = ('bash', 'iverilog', 'vvp', 'ngspice', 'magic', 'yosys', 'openroad')
    missing = [name for name in needed if not shutil.which(name)]
    if not (shutil.which('netgen-lvs') or shutil.which('netgen')):
        missing.append('netgen-lvs/netgen')
    if importlib.util.find_spec('klayout') is None:
        missing.append('Python klayout')
    require(not missing, f'Missing tools: {", ".join(missing)}')
    env = dict(os.environ, ORFS=str(Path(orfs).resolve()), SKIP_SYNTH='0')

    runs = ROOT / 'project_runs'
    runs.mkdir(exist_ok=True)
    work = Path(tempfile.mkdtemp(prefix='run-', dir=runs))
    print(f'Project output: {work}', flush=True)
    p1, p2, p3 = (work / name for name in ('phase1', 'phase2', 'phase3'))
    copy_inputs('phase1', p1, RTL)
    run(['iverilog', '-g2012', '-s', 'tb_top_bcd_adder', '-o', 'bcd_test.vvp', *RTL], p1, p1 / 'compile.log')
    require(RTL_PASS in run(['vvp', 'bcd_test.vvp'], p1, p1 / 'simulation.log'), 'Phase I RTL verification failed.')
    print('Phase I PASS', flush=True)

    copy_inputs('phase2', p2, ('run_phase2.sh', 'full_adder.mag', 'nand2_euler.mag',
                'full_adder_cmos.spice', 'full_adder_cmos_tb.cir', 'full_adder_pex_tb.cir'))
    run(['bash', 'run_phase2.sh'], p2, p2 / 'phase2.log')
    check_phase2(p2)
    print('Phase II PASS', flush=True)

    copy_inputs('phase3', p3, ('run_phase3.sh', 'constraints/top_bcd_adder.sdc', 'scripts/synth.tcl',
                'scripts/dont_use.txt', 'scripts/pnr.tcl', 'scripts/verilog2cdl.py',
                'sim/gl_flatten.tcl', 'sim/tb_gl_exhaustive.v'))
    run(['bash', 'run_phase3.sh'], p3, p3 / 'phase3.log', env)
    check_phase3(p3)
    print('Phase III PASS', flush=True)

    output = run([sys.executable, str(ROOT / 'phase4/run_phase4.py'), '--baseline-pex',
                  str(p2 / 'full_adder_pex.spice')], ROOT, work / 'phase4.log')
    require('Phase IV PASS' in output, 'Phase IV did not report PASS.')
    print(output, end='')
    print('Project PASS: Phases I–IV.')


if __name__ == '__main__':
    try:
        main()
    except (OSError, RuntimeError, ValueError) as error:
        print(f'Project FAIL: {error}', file=sys.stderr)
        sys.exit(1)
