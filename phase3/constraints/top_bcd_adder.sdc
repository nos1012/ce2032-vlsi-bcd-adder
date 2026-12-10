# Timing constraints for top_bcd_adder (CE2032 Phase III)
# The RTL is purely combinational (no clock port), so a VIRTUAL clock is used
# to give the input->output paths a timing reference.
set clk_period 10.0
create_clock -name vclk -period $clk_period
set_clock_uncertainty 0.25 [get_clocks vclk]

# Budget 20% of the period for the external logic on each side
set_input_delay  -clock vclk -max 2.0 [all_inputs]
set_input_delay  -clock vclk -min 0.5 [all_inputs]
set_output_delay -clock vclk -max 2.0 [all_outputs]
set_output_delay -clock vclk -min 0.0 [all_outputs]

set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [all_inputs]
set_load 0.033 [all_outputs]
