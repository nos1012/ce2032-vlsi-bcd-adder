# Run in a scratch copy of phase2 with Magic: magic -dnull -noc -T scmos < extract_rc.tcl
path search +.
load full_adder
extract style lambda=0.5
extract do resistance
extract all
ext2sim labels on
ext2sim
select top cell
extresist all
ext2spice lvs
ext2spice lvs no
ext2spice cthresh 0
ext2spice rthresh 0
ext2spice extresist on
ext2spice -o full_adder_rc.spice
quit -noprompt
