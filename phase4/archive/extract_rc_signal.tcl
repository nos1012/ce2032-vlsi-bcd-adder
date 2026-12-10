# Diagnostic extraction on flattened layout, excluding supply nets.
path search +.
load full_adder_flat
extract style lambda=0.5
extract do resistance
extract all
select top cell
extresist ignore VDD
extresist ignore GND
extresist all
ext2spice lvs
ext2spice lvs no
ext2spice cthresh 0
ext2spice rthresh 0
ext2spice extresist on
ext2spice -o full_adder_signal_rc.spice
quit -noprompt
