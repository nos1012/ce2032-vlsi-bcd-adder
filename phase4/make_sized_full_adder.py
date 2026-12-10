"""Build a trial full-adder Magic script from the Phase II layout generator."""
from pathlib import Path

source = Path('../phase2/create_full_adder_layout.tcl').read_text()
source = source.replace('set phase2_dir /media/sf_bcd_project/phase2', 'set phase2_dir .')
old = '    magic::getcell nand2_euler child 0 0'
new = '''    if {$i == 5} {
        magic::getcell nand2_u6_trial child 0 0
    } elseif {$i == 7} {
        magic::getcell nand2_u8_trial child 0 0
    } else {
        magic::getcell nand2_euler child 0 0
    }'''
if source.count(old) != 1:
    raise ValueError('Expected gate placement not found')
source = source.replace(old, new)
old_y = '            set pin_y 69\n        }'
new_y = '''            set pin_y 69
            if {$gate == 7} {
                set pin_y 76
                draw_layer m1 [expr {$access_x - 4}] 66 [expr {$access_x + 4}] 80
            }
        }'''
if source.count(old_y) != 1:
    raise ValueError('Expected output access not found')
Path('full_adder_sized_trial.tcl').write_text(source.replace(old_y, new_y))
