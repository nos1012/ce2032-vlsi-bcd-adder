# OpenROAD physical design: floorplan, PDN, placement, (CTS n/a), routing, STA.
# Run: openroad -exit scripts/pnr.tcl   (env: PLAT = ORFS sky130hd platform dir)
set plat  $::env(PLAT)
set top   top_bcd_adder
set util  40
set dens  0.55
set ::env(MIN_ROUTING_LAYER) met1
set ::env(MIN_CLK_ROUTING_LAYER) met3
set ::env(MAX_ROUTING_LAYER) met5

read_lef     $plat/lef/sky130_fd_sc_hd.tlef
read_lef     $plat/lef/sky130_fd_sc_hd_merged.lef
read_liberty $plat/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
read_verilog results/${top}_synth.v
link_design  $top
read_sdc     constraints/${top}.sdc

# ---- Task 3.2 Floorplan: core utilization 40 %, aspect ratio 1.0 --------
initialize_floorplan -utilization $util -aspect_ratio 1.0 -core_space 10 -site unithd
source $plat/make_tracks.tcl
source $plat/setRC.tcl 
puts "FLOORPLAN: [ord::get_die_area] / core [ord::get_core_area]"

place_pins -hor_layers met3 -ver_layers met2 -random
global_placement -skip_io -density $dens
place_pins -hor_layers met3 -ver_layers met2

# ---- Task 3.2 Power planning: rings + vertical stripes + rails -----------
set ::env(TAP_CELL_NAME) sky130_fd_sc_hd__tapvpwrvgnd_1
source $plat/tapcell.tcl
add_global_connection -net VDD -pin_pattern {^VPWR$} -power
add_global_connection -net VDD -pin_pattern {^VPB$}  -power
add_global_connection -net VSS -pin_pattern {^VGND$} -ground
add_global_connection -net VSS -pin_pattern {^VNB$}  -ground
set_voltage_domain -name CORE -power VDD -ground VSS
define_pdn_grid -name grid -voltage_domains CORE
add_pdn_ring   -grid grid -layers {met4 met5} -widths 1.6 -spacings 1.6 -core_offsets 2
add_pdn_stripe -grid grid -layer met1 -width 0.48 -followpins
add_pdn_stripe -grid grid -layer met4 -width 1.6 -pitch 14.0 -offset 4.0
add_pdn_connect -grid grid -layers {met1 met4}
add_pdn_connect -grid grid -layers {met4 met5}
pdngen

# ---- Task 3.3 Placement --------------------------------------------------
global_placement -density $dens
estimate_parasitics -placement
# repair_design is intentionally NOT run: the pre-repair netlist has 0 max-slew/cap/fanout
# violations and repair_design only up-sized 28 cells (area 274 -> 542 um^2). Re-checked after route.
sta::redirect_file_begin reports/pre_repair_design_rules.rpt
report_check_types -max_slew -max_capacitance -max_fanout -violators
sta::redirect_file_end
detailed_placement
check_placement -verbose
estimate_parasitics -placement
report_checks -path_delay max -format full_clock_expanded -digits 3 > reports/place_timing.rpt

# ---- CTS: the design has no clock port -> nothing to build ---------------
puts "CTS: skipped (purely combinational design, virtual clock only)"

# ---- Routing -------------------------------------------------------------
source $plat/fastroute.tcl
global_route -guide_file results/${top}.guide -congestion_iterations 30
detailed_route -output_drc reports/route_drc.rpt -verbose 1
sta::redirect_file_begin reports/area.rpt
report_design_area
sta::redirect_file_end
filler_placement {sky130_fd_sc_hd__fill_1 sky130_fd_sc_hd__fill_2 sky130_fd_sc_hd__fill_4 sky130_fd_sc_hd__fill_8}
check_placement -verbose

# ---- Task 3.4 Post-route STA (OpenSTA inside OpenROAD) -------------------
estimate_parasitics -global_routing
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file $plat/rcx_patterns.rules
write_spef results/${top}.spef
read_spef results/${top}.spef

report_checks -path_delay max -group_path_count 3 -format full_clock_expanded -fields {slew cap input_pins fanout} -digits 3 > reports/sta_setup.rpt
report_checks -path_delay min -group_path_count 3 -format full_clock_expanded -fields {slew cap input_pins fanout} -digits 3 > reports/sta_hold.rpt
report_check_types -max_slew -max_capacitance -max_fanout -violators > reports/sta_design_rules.rpt
report_wns > reports/wns.rpt
report_tns > reports/tns.rpt
report_worst_slack -max  > reports/ws_setup.rpt
report_worst_slack -min  > reports/ws_hold.rpt
report_power > reports/power.rpt
sta::redirect_file_begin reports/cell_usage.rpt
report_cell_usage
sta::redirect_file_end
sta::redirect_file_begin reports/antenna.rpt
catch { check_antennas -verbose }
sta::redirect_file_end

write_db     results/${top}.odb
write_def    results/${top}.def
write_verilog results/${top}_pnr.v
write_sdc    results/${top}_pnr.sdc
puts "PNR DONE"
