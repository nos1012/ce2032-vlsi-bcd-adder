# Yosys logic synthesis -> sky130_fd_sc_hd. Run: yosys -c scripts/synth.tcl
set lib   $::env(LIB)
set top   top_bcd_adder
set rtl   {../phase1/adder_4bit.sv ../phase1/correction_logic.sv ../phase1/decoder_7seg.sv ../phase1/top_bcd_adder.sv}
set period_ps [expr {int($::env(CLK_PERIOD_NS) * 1000)}]
set dont_use [list]
foreach c [split [string trim [read [open scripts/dont_use.txt]]]] { lappend dont_use -dont_use $c }

yosys -import
read_liberty -overwrite -setattr liberty_cell -lib $lib
foreach f $rtl { read_verilog -sv $f }
hierarchy -check -top $top
synth -top $top -flatten
opt -purge
abc -D $period_ps -liberty $lib {*}$dont_use
setundef -zero
hilomap -singleton -hicell sky130_fd_sc_hd__conb_1 HI -locell sky130_fd_sc_hd__conb_1 LO
splitnets
opt_clean -purge
insbuf -buf sky130_fd_sc_hd__buf_4 A X
tee -o reports/synth_stat.rpt stat -liberty $lib
write_verilog -noattr -noexpr -nohex -nodec results/${top}_synth.v
