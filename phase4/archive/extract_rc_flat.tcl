# Experimental flattened extraction; run in rc_work, inspect log and LVS before use.
path search +.
load full_adder
flatten -dotoplabels full_adder_flat
load full_adder_flat
save
extract style lambda=0.5
extract do resistance
extract all
select top cell
extresist all
ext2spice lvs
ext2spice lvs no
ext2spice cthresh 0
ext2spice rthresh 0
ext2spice extresist on
ext2spice -o full_adder_flat_rc.spice
quit -noprompt
