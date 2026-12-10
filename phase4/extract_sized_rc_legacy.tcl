path search +.
load full_adder_sized_flat_v2
extract style lambda=0.5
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
ext2spice -o full_adder_sized_legacy_rc.spice
quit -noprompt
