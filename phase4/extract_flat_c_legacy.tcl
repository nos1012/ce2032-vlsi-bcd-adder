# Identical flattened layout and Magic version as the baseline RC extraction.
path search +.
load full_adder_flat
extract style lambda=0.5
extract all
ext2spice lvs
ext2spice lvs no
ext2spice cthresh 0
ext2spice rthresh 0
ext2spice extresist off
ext2spice -o full_adder_flat_legacy_c.spice
quit -noprompt
