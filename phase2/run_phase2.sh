#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

echo "=== 1. Pre-layout Ngspice verification ==="
ngspice -b full_adder_cmos_tb.cir > phase2_simulation.log 2>&1
cat phase2_simulation.log

echo "=== 2. Magic DRC check and SPICE extraction (LVS + PEX) ==="
magic -dnull -noc -T scmos <<'EOF' > phase2_magic.log 2>&1
path search +.
load nand2_euler
magic::drc check
magic::drc catchup
magic::drc count total
load full_adder
magic::drc check
magic::drc catchup
magic::drc count total
magic::extract style lambda=0.5
magic::extract all
magic::ext2spice lvs
magic::ext2spice -o full_adder.spice
magic::ext2spice lvs no
magic::ext2spice cthresh 0
magic::ext2spice rthresh 0
magic::ext2spice -o full_adder_pex.spice
magic::quit -noprompt
EOF
cat phase2_magic.log

echo "=== 3. Netgen LVS ==="
NETGEN_CMD=""
if command -v netgen-lvs >/dev/null 2>&1; then
    NETGEN_CMD="netgen-lvs"
elif command -v netgen >/dev/null 2>&1; then
    NETGEN_CMD="netgen"
else
    echo "Error: neither netgen-lvs nor netgen found in PATH." >&2
    exit 1
fi

"$NETGEN_CMD" -batch lvs \
    "full_adder_cmos.spice FULL_ADDER" \
    "full_adder.spice full_adder" \
    > phase2_lvs.log 2>&1
cat phase2_lvs.log

echo "=== 4. Post-layout Ngspice verification ==="
ngspice -b full_adder_pex_tb.cir > phase2_postlayout_simulation.log 2>&1
cat phase2_postlayout_simulation.log
