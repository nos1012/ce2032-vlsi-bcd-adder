# Turn the post-route netlist into behavioural Verilog (cell functions from the liberty) for iverilog
yosys -import
read_liberty -ignore_miss_func $::env(LIB)
read_verilog results/top_bcd_adder_pnr.v
hierarchy -top top_bcd_adder
flatten
opt_clean -purge
write_verilog -noattr sim/top_bcd_adder_gl.v
