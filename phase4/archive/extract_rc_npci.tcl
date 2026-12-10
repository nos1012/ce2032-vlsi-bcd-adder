# Diagnostic: limit resistance extraction to NPCI only.
path search +.
load full_adder_flat
extract style lambda=0.5
extresist include NPCI
extract do resistance
extract all
select top cell
ext2spice lvs
ext2spice lvs no
ext2spice cthresh 0
ext2spice rthresh 0
ext2spice extresist on
ext2spice -o full_adder_npci_rc.spice
quit -noprompt
