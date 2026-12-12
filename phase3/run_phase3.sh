#!/usr/bin/env bash
# One-shot Phase III flow: Yosys -> OpenROAD (floorplan/PDN/place/route/STA) -> GDSII -> DRC -> LVS -> gate-level sim.
# Prereqs on PATH: yosys, openroad (>= v2.0-17xxx), iverilog; python3 with `pip install klayout`.
# Extra: ./scripts/recheck.sh = RTL-free re-check (STA + period sweep, DRC, LVS, exhaustive gate-level sim)
# Env: ORFS = path to OpenROAD-flow-scripts checkout (needs flow/platforms/sky130hd, sky130hs, flow/util)
#   git clone --depth 1 https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts.git
set -euo pipefail
cd "$(dirname "$0")"
: "${ORFS:?set ORFS=/path/to/OpenROAD-flow-scripts}"
ORFS=$(cd "$ORFS" && pwd)
export PLAT=$ORFS/flow/platforms/sky130hd
export LIB=$PLAT/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
export CLK_PERIOD_NS=10
mkdir -p results reports logs sim
TOP=top_bcd_adder

# phase3/ and phase1/ are sibling directories under the project root.
# No RTL at hand?  scripts/recheck.sh re-verifies the shipped database without it.
for f in adder_4bit correction_logic decoder_7seg top_bcd_adder tb_top_bcd_adder; do
  [ -f "../phase1/$f.sv" ] || { echo "ERROR: ../phase1/$f.sv not found"; exit 1; }
done

W=$(mktemp -d)
trap 'rm -f -- "$W/$TOP.def" "$W/merged.lef" "$W/$TOP.gds" "$W/gl_exhaustive.vvp"; rmdir -- "$W"' EXIT
run_drc() {
  echo "KLayout BEOL DRC (log: logs/drc.log)"
  "$@" python3 -u "$ORFS/flow/util/klayout_drc.py" --deck "$PLAT/drc/sky130hd_drc.py" \
   --in-gds results/$TOP.gds --report-file reports/drc_klayout.lyrdb > logs/drc.log 2>&1
}

if [ "${RESUME_VERIFY:-0}" = 1 ]; then
  for ext in gds def spef; do
    [ -s "results/$TOP.$ext" ] || { echo "ERROR: missing results/$TOP.$ext"; exit 1; }
  done
  grep -q 'PNR DONE' logs/pnr.log
  echo 'Reusing the routed layout. Running LVS and gate-level tests first.'
else
  # SKIP_SYNTH=1 skips Yosys and reuses the shipped results/top_bcd_adder_synth.v
  if [ "${SKIP_SYNTH:-0}" != 1 ]; then
    yosys -c scripts/synth.tcl                      > logs/synth.log 2>&1
  fi
  openroad -exit scripts/pnr.tcl                    > logs/pnr.log   2>&1

  # GDSII: the KLayout tech file expects ./merged.lef (tech LEF + cell LEF)
  cp "results/$TOP.def" "$W/"
  cat <(sed '/^END LIBRARY/d' "$PLAT/lef/sky130_fd_sc_hd.tlef") "$PLAT/lef/sky130_fd_sc_hd_merged.lef" > "$W/merged.lef"
  (cd "$W" && python3 "$ORFS/flow/util/def2stream.py" --design-name "$TOP" --in-def "$TOP.def" \
     --in-files "$PLAT/gds/sky130_fd_sc_hd.gds" --out-file "$TOP.gds" --tech-file "$PLAT/sky130hd.lyt") > logs/gds_streamout.log 2>&1
  cp "$W/$TOP.gds" results/
  run_drc timeout -k 10s "${DRC_TIMEOUT:-180s}" nice -n 10
fi
python3 scripts/verilog2cdl.py results/${TOP}_pnr.v "$PLAT/cdl/sky130hd.cdl" results/${TOP}_lvs.cdl
run_lvs() {
  echo "KLayout LVS (log: logs/lvs.log)"
  "$@" python3 -u "$ORFS/flow/util/klayout_lvs.py" --deck "$PLAT/lvs/sky130hd_lvs.py" --in-gds results/$TOP.gds \
   --cdl-file results/${TOP}_lvs.cdl --top-cell $TOP --report-file reports/lvs_klayout.lvsdb > logs/lvs.log 2>&1
}
if [ "${RESUME_VERIFY:-0}" = 1 ]; then
  run_lvs timeout -k 10s "${LVS_TIMEOUT:-180s}" nice -n 10 || {
    status=$?
    echo "Phase III LVS did not complete (exit $status). See logs/lvs.log."
    exit "$status"
  }
else
  run_lvs timeout -k 10s "${LVS_TIMEOUT:-180s}" nice -n 10
fi

# gate-level re-run of the Phase I testbench
yosys -q -c sim/gl_flatten.tcl
iverilog -g2012 -s tb_top_bcd_adder -o sim/gl.vvp sim/${TOP}_gl.v ../phase1/decoder_7seg.sv ../phase1/tb_top_bcd_adder.sv
(cd sim && vvp gl.vvp > ../logs/gate_level_simulation.log; rm -f gl.vvp bcd_adder_waveform.vcd)
iverilog -g2012 -s tb_gl_exhaustive -o "$W/gl_exhaustive.vvp" sim/tb_gl_exhaustive.v sim/${TOP}_gl.v
vvp "$W/gl_exhaustive.vvp" > logs/gate_level_exhaustive.log
grep -F 'PASS: post-route netlist, 200/200 BCD vectors correct (sum, carry, 7-seg)' logs/gate_level_exhaustive.log

if [ "${RESUME_VERIFY:-0}" = 1 ]; then
  run_drc timeout -k 10s "${DRC_TIMEOUT:-300s}" nice -n 10 || {
    status=$?
    echo "Phase III DRC did not complete (exit $status). See logs/drc.log."
    exit "$status"
  }
fi

if [ "${RESUME_VERIFY:-0}" = 1 ]; then
  grep -Eq '^[[:space:]]*([0-9]+(\.[0-9]+)?s[[:space:]]+)?Total violations:[[:space:]]*0[[:space:]]*$' logs/drc.log ||
    { echo 'Phase III DRC: zero violations not confirmed. See logs/drc.log.'; exit 1; }
  grep -Fq 'Congratulations! Netlists match.' logs/lvs.log ||
    { echo 'Phase III LVS: netlist match not confirmed. See logs/lvs.log.'; exit 1; }
  test -f reports/route_drc.rpt && test ! -s reports/route_drc.rpt ||
    { echo 'Phase III routing report missing or contains violations.'; exit 1; }
  echo 'Phase III verification PASS'
fi

echo "WNS/TNS : $(cat reports/wns.rpt) / $(cat reports/tns.rpt)"
echo "setup   : $(cat reports/ws_setup.rpt)   hold: $(cat reports/ws_hold.rpt)"
grep "Total violations" logs/drc.log; tail -1 logs/lvs.log; tail -2 logs/gate_level_simulation.log | head -1
