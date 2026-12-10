"""Generate trial Magic NAND layouts; DRC/LVS must pass before use."""
from pathlib import Path

source = Path('../phase2/create_nand2_euler.tcl').read_text()
for label, bounds in {
    'u6': (40, 54, 82, 96, 70, 110, 100),
    'u8': (36, 68, 80, 112, 74, 120, 116),
}.items():
    n0, n1, p0, p1, well0, well1, poly1 = bounds
    replacements = {
        'draw_layer nwell 10 56 102 114': f'draw_layer nwell 10 {well0} 102 {well1}',
        'draw_layer pdiff 20 82 80 88': f'draw_layer pdiff 20 {p0} 80 {p1}',
        'draw_layer ndiff 20 40 80 46': f'draw_layer ndiff 20 {n0} 80 {n1}',
        'draw_layer poly 34 30 36 90': f'draw_layer poly 34 30 36 {poly1}',
        'draw_layer poly 56 30 58 90': f'draw_layer poly 56 30 58 {poly1}',
    }
    script = source
    for old, new in replacements.items():
        if script.count(old) != 1:
            raise ValueError(old)
        script = script.replace(old, new)
    script = script.replace('set cell_path /media/sf_bcd_project/phase2/nand2_euler',
                            f'set cell_path nand2_{label}')
    Path(f'nand2_{label}_trial.tcl').write_text(script)
