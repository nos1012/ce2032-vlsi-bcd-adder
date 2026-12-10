from pathlib import Path

template = Path('../phase2/full_adder_pex_tb.cir').read_text()
cases = {
    'cpex': ('rc_work/full_adder_sized_trial_v2_pex.spice', 'full_adder_sized_trial_v2'),
    'rc': ('rc_work/full_adder_sized_legacy_rc.spice', 'full_adder_sized_flat_v2'),
}
for name, (netlist, subckt) in cases.items():
    text = template.replace('full_adder_pex.spice', netlist)
    text = text.replace('XFA a b ci s co vdd 0 full_adder', 'XFA a b ci s co vdd 0 ' + subckt)
    Path(f'sized_layout_truth_{name}.cir').write_text(text)
