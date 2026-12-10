path search +.
load nand2_u6_trial
source ../nand2_u6_trial.tcl
puts "U6 DRC: [magic::drc count total]"
load nand2_u8_trial
source ../nand2_u8_trial.tcl
puts "U8 DRC: [magic::drc count total]"
quit -noprompt
