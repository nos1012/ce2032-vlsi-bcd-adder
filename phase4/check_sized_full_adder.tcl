path search +.
load full_adder_sized_trial_v2
source ../full_adder_sized_trial.tcl
magic::drc count total
extract style lambda=0.5
extract all
ext2spice lvs
ext2spice -o full_adder_sized_trial_v2.spice
ext2spice lvs no
ext2spice cthresh 0
ext2spice rthresh 0
ext2spice -o full_adder_sized_trial_v2_pex.spice
quit -noprompt
