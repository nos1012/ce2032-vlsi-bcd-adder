#!/usr/bin/env bash
# Re-verify the SHIPPED Phase III database without RTL and without re-running P&R:
#   STA (OpenSTA/OpenROAD) on post-route netlist+SPEF, KLayout DRC, KLayout LVS, exhaustive gate-level sim.
# Needs: openroad, iverilog, python3 with `pip install klayout`, ORFS checkout (platform sky130hd + flow/util).
# Usage: ORFS=/path/to/OpenROAD-flow-scripts ./scripts/recheck.sh
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ORFS:?set ORFS=/path/to/OpenROAD-flow-scripts}"
export PLAT=$ORFS/flow/platforms/sky130hd
TOP=top_bcd_adder
mkdir -p logs reports
T=$(mktemp -d)

openroad -exit scripts/sta_signoff.tcl > logs/recheck_sta.log 2>&1
grep "^SWEEP" logs/recheck_sta.log > reports/sta_period_sweep.rpt

python3 $ORFS/flow/util/klayout_drc.py --deck $PLAT/drc/sky130hd_drc.py --in-gds results/$TOP.gds \
        --report-file $T/drc.lyrdb > logs/recheck_drc.log 2>&1
python3 scripts/verilog2cdl.py results/${TOP}_pnr.v $PLAT/cdl/sky130hd.cdl $T/lvs.cdl > /dev/null
python3 $ORFS/flow/util/klayout_lvs.py --deck $PLAT/lvs/sky130hd_lvs.py --in-gds results/$TOP.gds \
        --cdl-file $T/lvs.cdl --top-cell $TOP --report-file $T/lvs.lvsdb 2>&1 | grep -v "Flatten" > logs/recheck_lvs.log

iverilog -g2012 -s tb_gl_exhaustive -o $T/gl.vvp sim/tb_gl_exhaustive.v sim/${TOP}_gl.v
vvp $T/gl.vvp > logs/gate_level_exhaustive.log

echo "setup/hold worst slack : $(grep -A1 'SUMMARY' logs/recheck_sta.log | tail -1) / $(grep 'worst slack' logs/recheck_sta.log | tail -1)"
grep "Total violations" logs/recheck_drc.log
tail -1 logs/recheck_lvs.log
grep -E "PASS|FAIL" logs/gate_level_exhaustive.log
