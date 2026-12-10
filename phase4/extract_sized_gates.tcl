path search +.
load nand2_u6_trial
extract style lambda=0.5
extract all
ext2spice lvs
ext2spice -o nand2_u6_trial.spice
load nand2_u8_trial
extract all
ext2spice lvs
ext2spice -o nand2_u8_trial.spice
quit -noprompt
