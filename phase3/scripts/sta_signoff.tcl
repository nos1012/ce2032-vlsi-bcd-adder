# Independent STA re-check of the shipped post-route database (no placement/routing is redone).
# Inputs : results/top_bcd_adder_pnr.v  results/top_bcd_adder.spef  constraints/top_bcd_adder.sdc
# Run    : PLAT=$ORFS/flow/platforms/sky130hd openroad -exit scripts/sta_signoff.tcl
read_lef     $::env(PLAT)/lef/sky130_fd_sc_hd.tlef
read_lef     $::env(PLAT)/lef/sky130_fd_sc_hd_merged.lef
read_liberty $::env(PLAT)/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_verilog results/top_bcd_adder_pnr.v
link_design  top_bcd_adder
read_sdc     constraints/top_bcd_adder.sdc
read_spef    results/top_bcd_adder.spef

puts "=== SETUP (max) worst path ==="
report_checks -path_delay max -digits 3 -fields {slew cap fanout}
puts "=== HOLD (min) worst path ==="
report_checks -path_delay min -digits 3 -fields {slew cap fanout}
puts "=== SUMMARY ==="
report_worst_slack -max
report_worst_slack -min
report_wns
report_tns
puts "=== DESIGN-RULE VIOLATORS (empty = none) ==="
report_check_types -max_slew -max_capacitance -max_fanout -violators
puts "=== DESIGN-RULE MARGINS ==="
report_check_types -max_slew -max_capacitance -max_fanout

# ---- Clock-period sweep on the same netlist + SPEF (netlist is NOT re-optimised) ----
# case A: I/O budget = 20 % of the period (as in constraints/top_bcd_adder.sdc comment)
# case B: I/O budget = 0 (pure in->out combinational delay + 0.25 ns uncertainty)
proc apply {period frac} {
  create_clock -name vclk -period $period
  set_clock_uncertainty 0.25 [get_clocks vclk]
  set d [expr {$frac*$period}]
  set_input_delay  -clock vclk -max $d [all_inputs]
  set_input_delay  -clock vclk -min [expr {0.05*$period}] [all_inputs]
  set_output_delay -clock vclk -max $d [all_outputs]
  set_output_delay -clock vclk -min 0.0 [all_outputs]
  set_driving_cell -lib_cell sky130_fd_sc_hd__buf_2 -pin X [all_inputs]
  set_load 0.033 [all_outputs]
}
foreach frac {0.2 0.0} {
  foreach p {10 8 7 6 5 4.5 4.0 3.5} {
    apply $p $frac
    puts [format "SWEEP io=%2.0f%% period=%5.2f ns  setup=%7.3f  hold=%7.3f" \
          [expr {$frac*100}] $p [expr {[sta::worst_slack_cmd max]*1e9}] [expr {[sta::worst_slack_cmd min]*1e9}]]
  }
}
exit
