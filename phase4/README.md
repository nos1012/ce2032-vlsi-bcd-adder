# Phase IV: logical effort and post-layout characterization

## Status and scope

The available full-custom layout is a 1-bit full adder, not the complete BCD adder. `task4_1_logical_effort.md` models the sensitized CI-to-S path of that cell. Its endpoint is a candidate critical path, not a demonstrated global BCD critical path: no Phase III gate-level timing report is available. The available LEVEL=1 models and SCMOS geometry are instructional, not foundry sign-off models. The work below completes a prototype sizing/layout/measurement cycle; absolute analytical-to-SPICE error and fabrication sign-off remain open.

Simulation logs and waveforms are grouped in `results/`. The Magic work directory `rc_work/` contains layouts, extracted netlists, and verification logs. Earlier diagnostic scripts are retained in `archive/`. Scripts and testbenches in this directory run from `phase4/` unless otherwise stated.

## Task 4.2: sizing with fixed off-path loads

For an illustrative load of 16 unit-inverter input capacitances, the original equal-sized path has input NAND capacitance 4/3 and electrical effort H=12. With g=4/3 and p=2 for each of the three gates, the equal-branch assumption in 4.1 gives F=85.33, ideal stage effort 4.40, and D=3*4.40+6=19.21 normalized units. This assumes both off-path gates scale with U6 so B remains 3. It is an idealized lower bound under that assumption, not a sizing solution for fixed off-path gates.

For a physically meaningful alternative keep U5, U7, U9 at size 1; let x be U6 and y be U8. Set the load to 12 unit NAND-input capacitances. The stage efforts are g(x+2), g*y/x and g*12/y. Minimizing their sum gives y=x² and y²=12x, hence x=12^(1/3)=2.289 and y=5.241. Stage efforts are 5.719, 3.053 and 3.053: equal stage efforts do not apply when the branching factor changes with x. Thus D=17.82 normalized units, compared with D=g*(3+1+12)+6=27.33 for all sizes 1. The factors scale both NMOS and PMOS of each NAND relative to a balanced NAND reference. They are not validated physical widths for the existing equal-width layout. Minimum widths, input loading, rise/fall asymmetry, off-path timing, and layout parasitics must be checked before implementation. Fixed wire capacitance and changing input branching are omitted.

An absolute time prediction requires a calibrated inverter delay unit tau and an actual load in physical capacitance units. Neither is specified by the example above. Do not multiply the example's D by an assumed tau or compare it numerically with an unrelated SPICE measurement.

An exploratory experiment (`make_sizing_experiment.py`) scales the NMOS and PMOS widths in U6 and U8 of the existing C-extracted netlist by 2.289 and 5.241, from 3 um to 6.868 um and 15.724 um respectively. It retains all original fixed parasitics, device areas, and perimeters: it is a schematic sensitivity test, not a layout-derived result or a physically complete transistor model. Under the 20 fF CI-to-S test it reports 0.5242 ns falling and 0.4819 ns rising, versus 0.8987 ns and 0.8635 ns in the baseline. All eight settled input vectors gave the expected sum and carry (`sizing_truth.log`). The analytical example's assumed output load is not calibrated to this 20 fF load.

The trial physical layout rounds U6 to Wn=Wp=7 um and U8 to Wn=Wp=16 um, with L=1 um; the other NANDs remain at Wn=Wp=3 um. `make_sized_gate_scripts.py` and `make_sized_full_adder.py` generate the layout scripts. Magic reported zero DRC errors for each cell and the assembled `rc_work/full_adder_sized_trial_v2.mag` (`sized_gate_drc.log`, `sized_full_adder_v2.log`). Netgen comparison against the 7/16 um transistor reference reports `Circuits match uniquely` (`sized_lvs.log`). Extracted transistor W/L values are 7/1 and 16/1 um in the two new cells. The trial has only been assessed under the candidate CI-to-S path and the listed operating point; other timing paths and transistor corners require characterization.

## Task 4.3: extraction

The existing `../phase2/full_adder_pex.spice` contains extracted capacitors but no explicit resistor elements. `rthresh 0` alone does not perform detailed resistance extraction. The original `extract_rc.tcl` crashes with the locally tested Magic 8.3.685; the tested legacy flow uses a flattened layout and Magic 8.3.105. See the [Magic extraction instructions](https://www.opencircuitdesign.com/magic/howto.html). From `phase4`, run the legacy extraction on the supplied flattened baseline in `rc_work/`:

```sh
cd rc_work
/usr/bin/magic -dnull -noc -T scmos < ../extract_rc_legacy.tcl > extract_rc_legacy.log 2>&1
```

Magic 8.3.685 segfaulted inside `ExtResisForDef` during resistance extraction, including for the flattened layout. The system Magic 8.3.105 completed `extract_rc_legacy.tcl` on the flattened layout and wrote `rc_work/full_adder_legacy_rc.spice` with 161 resistors and 235 capacitors. The same flow produced `rc_work/full_adder_sized_legacy_rc.spice` from the sized layout. `reduce_rc_for_lvs.py` collapses resistors and removes capacitors for topology-only comparisons: Netgen reports `Circuits match uniquely`, with 36 MOS and 23 nets for both (`rc_short_lvs.log`, `sized_rc_short_lvs.log`). This validates MOS connectivity after shorting resistors, not the extracted RC values. The RC netlists contain `FLOATING` annotations and zero source/drain areas/perimeters; the effect and physical accuracy of these extraction details remain to be validated. Treat them as experimental, not sign-off PEX.

## Task 4.4: transient measurement

`ci_sum_pex_tb.cir` fixes A=0, B=1 (P=1), drives CI with 100 ps edges and adds a 20 fF output capacitor. It measures both CI-to-S polarities at 50% of 5 V; 20 fF is an explicit test load, not the example's 16 inverter loads. In Linux, from this directory:

```sh
ngspice -b ci_sum_pex_tb.cir | tee results/ci_sum_pex.log
```

The testbench uses the existing capacitance-only extraction. The Ubuntu VM run measured CI rising to S falling at 0.8987 ns and CI falling to S rising at 0.8635 ns with the stated 20 fF load. An experimental run of `ci_sum_rc_tb.cir` on the unvalidated legacy RC netlist measured 2.788 ns and 2.594 ns, respectively. These figures cannot be interpreted as the effect of resistance alone: the RC netlist also changes extraction details. To isolate resistance within the same legacy netlist, `make_rc_short_sim.py` replaces every extracted resistor by 0.01 ohm while preserving all capacitors and devices; the matched transient gave 2.735 ns and 2.555 ns. The experimental RC increments are therefore 0.053 ns (1.94%) and 0.039 ns (1.53%). The near-short is a numerical approximation and these results inherit the extraction limitations above.

The sized layout was measured with the same stimulus and load. Both sized C-only and experimental RC netlists passed the eight settled truth-table vectors (see `sized_layout_truth_cpex.log` and `sized_layout_truth_rc.log`).

| Extracted model | Baseline fall / rise (ns) | Sized fall / rise (ns) | Reduction fall / rise |
|---|---:|---:|---:|
| Capacitance only | 0.8987 / 0.8635 | 0.5192 / 0.4772 | 42.2% / 44.7% |
| Experimental RC | 2.7884 / 2.5945 | 1.7932 / 1.5949 | 35.7% / 38.5% |

These are measured CI-to-S values for A=0, B=1, not the top-level BCD critical path. The idealized sizing example predicts 27.33 versus 17.82 normalized units, a 34.8% reduction, but assumes H=12 and topology-only parasitics; the physical 20 fF load has not been related to that H. Therefore the numerical percentages are not a calibrated analytical-versus-SPICE comparison. Calibrating tau and effective input capacitance for the exact load, resolving RC extraction/device properties, and characterizing other paths and PVT corners remain necessary for full sign-off.

The old Phase II report records 0.851 ns CI-to-S falling with no explicit output load, but that number is not a matched comparison to this 20 fF test or proof of a global critical path. The existing pre-layout LEVEL=1 setup also omits explicit gate capacitance parameters and reports near-zero delays, so it is unsuitable for delay calibration.
