# Phase II: 1-bit static-CMOS Full Adder

The selected custom arithmetic leaf cell is a 1-bit Full Adder. It uses nine
2-input NAND gates so every transistor-level NAND2 uses the common Euler order
A-B in both its pull-up and pull-down networks. This is a per-gate Euler path,
not one uninterrupted path across the full adder.

```text
NAB      = NAND(A, B)
NA_NAB   = NAND(A, NAB)
NB_NAB   = NAND(B, NAB)
P        = NAND(NA_NAB, NB_NAB)       ; A xor B
NPCI     = NAND(P, CI)
NP_NPCI  = NAND(P, NPCI)
NCI_NPCI = NAND(CI, NPCI)
S        = NAND(NP_NPCI, NCI_NPCI)    ; P xor CI
CO       = NAND(NAB, NPCI)            ; A*B + P*CI
```

The NAND2 topology shares `NAB` and `NPCI` between the sum and carry logic.
Nine NAND2 gates contain 36 MOSFETs.

## Provisional device sizing and models

The prototype assumes `lambda = 0.5 um`, `L = 2 lambda`, `Wp = 6 lambda`, and
`Wn = 6 lambda` for each NMOS in the two-device pull-down stack. With that
illustrative mapping, each device has `L = 1 um` and `W = 3 um`. The sizing
accounts approximately for the two-device NMOS stack and a 2:1 PMOS/NMOS
mobility ratio relative to a minimum inverter baseline.

The SCMOS layout uses 4-lambda contacts and wider active and metal features.
The LEVEL=1 SPICE models and the physical lambda mapping are provisional; they
are not foundry-qualified models or dimensions. Confirm the course technology
parameters before sign-off.

## Transistor-level simulation

Run the exhaustive transient test from this directory in Ubuntu:

```bash
ngspice -b full_adder_cmos_tb.cir
```

The testbench applies all eight binary input combinations in order and samples
S and CO after each input transition settles. The saved run is in
`phase2_simulation.log`; the measured values match the full-adder truth table:

| A | B | CI | S | CO |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 0 | 0 |
| 0 | 0 | 1 | 1 | 0 |
| 0 | 1 | 0 | 1 | 0 |
| 0 | 1 | 1 | 0 | 1 |
| 1 | 0 | 0 | 1 | 0 |
| 1 | 0 | 1 | 0 | 1 |
| 1 | 1 | 0 | 0 | 1 |
| 1 | 1 | 1 | 1 | 1 |

The output voltages are near 0 V for logic 0 and 5 V for logic 1. This verifies
the Boolean behavior of the prototype only; the illustrative models do not
validate a fabrication process.

## SCMOS layout and DRC

`nand2_euler.mag` is the standalone NAND2 Euler tile. Its Magic DRC was
resolved to zero errors using 4-lambda contacts, 6-lambda active widths, and
legal metal enclosures. `full_adder.mag` contains nine hierarchical NAND2
instances, shared VDD/GND rails, M2/M3 signal routing, and A, B, CI, S, CO,
VDD, and GND ports. The assembled cell was saved after Magic DRC reported
**zero errors**.

The layout source generators are `create_nand2_euler.tcl` and
`create_full_adder_layout.tcl`. Open each cell normally in Magic and source its
generator at the Magic Tcl prompt; do not pass these scripts through `-rcfile`.
For example:

```bash
magic -T scmos full_adder.mag
```

Then, at Magic's Tcl prompt:

```tcl
source /media/sf_bcd_project/phase2/create_full_adder_layout.tcl
magic::drc count
```

DRC confirms geometry, not electrical connectivity. Visually inspect the
hierarchy and verify the extracted netlist before treating the layout as
complete.

## Verification workflow (DRC, LVS, and post-layout)

Run the end-to-end Phase II verification script from this directory in the
Ubuntu VM:

```bash
chmod +x run_phase2.sh
./run_phase2.sh
```

`run_phase2.sh` executes:
1. Pre-layout Ngspice truth-table and `tpdr`/`tpdf` check (`full_adder_cmos_tb.cir`).
2. Magic SCMOS DRC check on `nand2_euler` and `full_adder`, plus extraction to
   `full_adder.spice` (LVS netlist) and `full_adder_pex.spice` (with parasitics).
3. Netgen LVS (`netgen-lvs` / `netgen`) comparing `full_adder_cmos.spice`
   (`FULL_ADDER`) against `full_adder.spice` (`full_adder`).
4. Post-layout Ngspice verification (`full_adder_pex_tb.cir`).

Before committing Phase II, confirm `phase2_magic.log` reports `0` DRC errors,
`phase2_lvs.log` reports `Circuits match uniquely.`, and transistor dimensions /
models are aligned with the course sign-off requirements.

## Verified results (`./run_phase2.sh`)

- **DRC (`nand2_euler` and `full_adder`)**: `Total DRC errors found: 0`
- **Netgen LVS (`FULL_ADDER` vs `full_adder`, `lambda=0.5`)**:
  `Circuits match uniquely.` (36 devices: 18 `pfet` + 18 `nfet`, 23 nets, 0 property errors; logged in `phase2_lvs.log` and `comp.out`)
- **Post-layout Ngspice (`full_adder_pex_tb.cir`, `phase2_postlayout_simulation.log`)**:
  All 8 truth-table states (`000`–`111`) pass (~0 V / 5 V) with extracted parasitic delays:
  - `tpdr_s = 0.505 ns`, `tpdf_s = 0.851 ns`
  - `tpdr_co = 0.417 ns`, `tpdf_co = 0.375 ns`
