###############################################################################
# Created by write_sdc
# Wed Dec  9 09:15:24 2026
###############################################################################
current_design top_bcd_adder
###############################################################################
# Timing Constraints
###############################################################################
create_clock -name vclk -period 10.0000 
set_clock_uncertainty 0.2500 vclk
set_input_delay 0.5000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {a[0]}]
set_input_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {a[0]}]
set_input_delay 0.5000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {a[1]}]
set_input_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {a[1]}]
set_input_delay 0.5000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {a[2]}]
set_input_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {a[2]}]
set_input_delay 0.5000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {a[3]}]
set_input_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {a[3]}]
set_input_delay 0.5000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {b[0]}]
set_input_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {b[0]}]
set_input_delay 0.5000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {b[1]}]
set_input_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {b[1]}]
set_input_delay 0.5000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {b[2]}]
set_input_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {b[2]}]
set_input_delay 0.5000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {b[3]}]
set_input_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {b[3]}]
set_input_delay 0.5000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {cin}]
set_input_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {cin}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {bcd_cout}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {bcd_cout}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {bcd_sum[0]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {bcd_sum[0]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {bcd_sum[1]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {bcd_sum[1]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {bcd_sum[2]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {bcd_sum[2]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {bcd_sum[3]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {bcd_sum[3]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {seg[0]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {seg[0]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {seg[1]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {seg[1]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {seg[2]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {seg[2]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {seg[3]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {seg[3]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {seg[4]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {seg[4]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {seg[5]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {seg[5]}]
set_output_delay 0.0000 -clock [get_clocks {vclk}] -min -add_delay [get_ports {seg[6]}]
set_output_delay 2.0000 -clock [get_clocks {vclk}] -max -add_delay [get_ports {seg[6]}]
###############################################################################
# Environment
###############################################################################
set_load -pin_load 0.0330 [get_ports {bcd_cout}]
set_load -pin_load 0.0330 [get_ports {bcd_sum[3]}]
set_load -pin_load 0.0330 [get_ports {bcd_sum[2]}]
set_load -pin_load 0.0330 [get_ports {bcd_sum[1]}]
set_load -pin_load 0.0330 [get_ports {bcd_sum[0]}]
set_load -pin_load 0.0330 [get_ports {seg[6]}]
set_load -pin_load 0.0330 [get_ports {seg[5]}]
set_load -pin_load 0.0330 [get_ports {seg[4]}]
set_load -pin_load 0.0330 [get_ports {seg[3]}]
set_load -pin_load 0.0330 [get_ports {seg[2]}]
set_load -pin_load 0.0330 [get_ports {seg[1]}]
set_load -pin_load 0.0330 [get_ports {seg[0]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin {X} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {cin}]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin {X} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {a[3]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin {X} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {a[2]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin {X} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {a[1]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin {X} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {a[0]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin {X} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {b[3]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin {X} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {b[2]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin {X} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {b[1]}]
set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin {X} -input_transition_rise 0.0000 -input_transition_fall 0.0000 [get_ports {b[0]}]
###############################################################################
# Design Rules
###############################################################################
