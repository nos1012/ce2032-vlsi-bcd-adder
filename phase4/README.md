# Phase IV: logical effort and post-layout characterization

## Demo command

From the repository root in Ubuntu with Python 3.8+, Magic (SCMOS), Netgen
LVS and Ngspice on `PATH`, run:

```sh
python3 phase4/run_phase4.py
```

The runner uses the Phase II C-PEX baseline and re-extracts the sized Magic
layout. It checks DRC, LVS, all eight full-adder truth-table vectors and both
CI-to-S delay improvements. It also runs the Logical Effort comparison and
four-bit carry tests. Each run creates its own `phase4/runs/run-*/phase4/results/`
directory with fresh logs and a `summary.txt` on success. Exit status `0`
means PASS and a nonzero status means FAIL. The same command can be called
from the future four-phase project runner.

The final Phase IV measured result is the C-PEX comparison of the baseline
and sized physical layouts. Legacy RC extraction and width-only carry sizing
are diagnostic experiments documented below. The Phase III post-route timing
report will establish the top-level BCD critical path separately.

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

## Task 4.4 follow-up: calibrated comparison and extracted-load diagnosis

The saved independent reference simulations (`calibrate_reference.cir`,
`calibrate_gate_cap.cir`) give an isolated NAND pin proxy of 2.3511 fF.
`python compare_logical_effort.py` uses that proxy and an inverter load-delay
slope to estimate the gate-only logical-effort delay. For the actual 20 fF
external load, H=8.5067, and the baseline/sized normalized delays are
22.6755/16.9521. Predictions undershoot the measured C-PEX delay by 88.82–93.14%.
The reference assumes a balanced unit inverter and ideal NAND strength; the
extracted equal-W devices and wiring do not satisfy those assumptions exactly.

`python analyze_pex_delay.py` independently expands the hierarchical extracted
netlists and computes a first-order parasitic-aware delay proxy. For each path
output i it uses C_eff,i = sum(C_ij * (1 - deltaV_j/deltaV_i)), with known
settled endpoint transitions of the sensitized path and zero deltaV for
unknown internal stack nodes. The external 20 fF appears only at S. The
resulting baseline effective capacitances at NPCI, NP_NPCI and S are 158.134,
129.042 and 134.959 fF; for the sized cell they are 157.524, 128.136 and
138.175 fF. These include local device and wiring capacitances, not just the
single-digit fF input capacitance used by the ideal model.

The proxy sums inverter load-delay slopes multiplied by each stage's effective
load divided by its relative width. Stage polarities alternate, and no additional
topology p term is added because extracted local capacitance is already included.
It is an analytical diagnostic, not a full logical-effort re-calibration or a
transient Miller model: actual node waveforms, input slew, NAND stack resistance,
and voltage-dependent capacitance are not modeled.

| C-PEX case | Ideal LE (ns) | Extracted-load proxy (ns) | Saved SPICE (ns) | Proxy error |
|---|---:|---:|---:|---:|
| Baseline fall | 0.061631 | 0.682022 | 0.898656 | -24.11% |
| Baseline rise | 0.071346 | 0.721881 | 0.863523 | -16.40% |
| Sized fall | 0.046075 | 0.380726 | 0.519181 | -26.67% |
| Sized rise | 0.053338 | 0.411952 | 0.477217 | -13.68% |

The large reduction in discrepancy supports the interpretation that missing
extracted loading is a major contributor. It does not establish the remaining
error's exact cause. `results/load_sweep.csv` contains saved 0/10/20/40/80 fF
measurements. A separate empirical linear interpolation fitted only to the 0 and
40 fF data predicts the held-out 20 fF point within 0.168% for all four models
and both polarities. This is a local consistency check, not independent theory
validation or evidence that RC values are physically accurate.

## Task 4.3 follow-up: RC extraction audit and outstanding check

Using the same flattened baseline layout and legacy Magic version, the C-only
and RC decks have exactly the same summed non-ground pair capacitance (712.71
fF), but the ground-pair total rises from 619.26 to 2577.11 fF. After collapsing
resistor-connected nodes, the largest changes include NPCI-to-GND (107.35 to
345.73 fF), NAB-to-GND (93.74 to 312.46 fF), and P-to-GND (90.45 to 297.64 fF).
`audit_rc_nodes.py` confirms all 59 flagged capacitor first terminals per RC
deck connect through extracted resistors to MOS terminals or ports. This is
connectivity evidence, not proof of correct capacitance or DC conduction.
Combined with the near-short experiment, it indicates that the large RC delay
increase cannot be attributed primarily to wire resistance. Extra substrate
capacitance or extraction accounting requires investigation; do not silently
delete flagged capacitors or call the RC network sign-off clean.

Next VM check (requires Magic and Ngspice):

```sh
# From phase4/; use the same legacy Magic version for both decks.
(cd rc_work && /usr/bin/magic -dnull -noc -T scmos < ../extract_flat_c_legacy.tcl > flat_c_extraction.log 2>&1)
ngspice -b ci_sum_flat_c_tb.cir | tee results/ci_sum_flat_c.log
python3 compare_extracted_caps.py
python3 audit_rc_nodes.py
python3 compare_logical_effort.py
python3 analyze_pex_delay.py
```

The VM run on 2026-12-06 (`results/ci_sum_flat_c.log`) completed the matched
flat C-only measurement at 27 C with a 20 fF output load, the same stimulus
and LEVEL=1 models as the legacy RC run. The recorded delay decomposition is:

| Model | Fall (ns) | Rise (ns) |
|---|---:|---:|
| Hierarchical C-only | 0.898656 | 0.863523 |
| Flat C-only | 1.488769 | 1.392997 |
| Legacy RC with resistors near-shorted | 2.735213 | 2.555430 |
| Legacy RC | 2.788402 | 2.594466 |

Even before enabling detailed resistance, flattening/extraction changes the
result by 0.590113/0.529474 ns. Changing from flat C-only to near-shorted RC
adds 1.246444/1.162433 ns; enabling extracted resistance then adds only
0.053189/0.039036 ns. These are differences between extraction configurations,
not a uniquely identified physical decomposition of capacitance and resistance.
The matched result strengthens the concern about substrate capacitance
accounting and differing device properties. Retain the RC results as
experimental; no capacitor corrections have been applied without validation.

The offline Python analyses above were executed successfully on the saved
files. Task 4.4 now has a documented numerical analytical-versus-SPICE
comparison with clear limitations. Task 4.3 remains experimental, and the
actual multi-bit carry propagation chain and top-level critical path remain to
be checked.

### Raw extraction diagnostic

`python diagnose_rc_capacitance.py` traces the extra ground capacitance back
to the raw `.res.ext` rnode values. For example, NPCI has 105.732 fF in `.ext`
and 238.390 fF summed across its `.res.ext` nodes; the exported RC deck has
238.38 fF more ground-pair capacitance than the flat C-only deck. NP_NPCI and
NCI_NPCI show the same additive pattern (176.90 and 178.63 fF). This is direct
evidence of the origin of the excess in the legacy export, but does not prove
which capacitance distribution is physically correct.

The script generates `rc_work/full_adder_rc_cap_matched_diagnostic.spice`, a
sensitivity-only deck with original RC resistance and MOS topology and scaled
capacitors. All distinct collapsed capacitor-pair totals are checked against
the flat C-only deck. This is not a corrected PEX netlist and does not replace
the original RC results. Run the prepared transient test in the VM:

```sh
python3 diagnose_rc_capacitance.py
ngspice -b ci_sum_rc_cap_matched_tb.cir | tee results/ci_sum_rc_cap_matched.log
```

The saved VM run on 2026-12-06 measured 1.517187 ns falling and 1.413927 ns
rising, only 1.91% and 1.50% above the flat C-only result. This sensitivity
experiment strongly supports excess exported capacitance as the major cause
of the delay discrepancy. It does not certify the rescaled deck as physical
PEX. The original RC results and their limitations are retained.

### Four-bit carry propagation chain (arithmetic adapter)

The 2026-12-06 VM runs cascade four custom C-PEX full adders with A=0000,
B=1111, a 20 fF load at CO and 100 ps CI edges. All four stages propagate
carry; settled CO and S3 levels confirm correct operation for both CI states.
This is a binary ripple-chain experiment, not the synthesized BCD datapath.

| Arc | Baseline (ns) | Sum-sized (ns) | Change |
|---|---:|---:|---:|
| CI to CO rising | 2.849317 | 3.381242 | +18.67% |
| CI to CO falling | 2.764117 | 3.121131 | +12.92% |
| CI to S3 rising | 3.191835 | 3.013755 | -5.58% |
| CI to S3 falling | 3.236930 | 3.198373 | -1.19% |

The Sum sizing increases the off-path U6 load on NPCI in the ideal model,
which predicts slower carry. The eight carry stages are U5/U9 repeated four
times. With equal gates, each U5 has branching factor 3, the first three U9
gates have branching factor 2, and the final U9 has branching factor 1. Thus
G=(4/3)^8=9.988721, B=648, H=20/2.3511=8.506656, and F=55060.96;
the constant-branch equal-stage target is 3.913862 and D=47.310894.
That target assumes branch loads scale with the on-path stage. For fixed
off-path sizes, `carry_chain_analysis.py` instead minimizes the explicit
stage-load sum. Baseline D=51.342209; Sum-sized D=58.453320 predicts slower
carry, consistent with the saved SPICE results. Its ideal carry-sized
candidate D=35.450244 uses widths from 3 to 33.628 um; these large sizes are
unverified and not directly layout-ready. The script generates a width-only
sensitivity deck using the original extracted capacitances. Test it with:

```sh
python3 carry_chain_analysis.py
ngspice -b carry_chain_4bit_width_trial_tb.cir | tee results/carry_chain_4bit_width_trial.log
```

The VM width-only simulation completed on 2026-12-06. Both CO and S3 settled
to the expected levels for CI=0 and CI=1.

| Arc | Baseline C-PEX (ns) | Width-only trial (ns) | Reduction |
|---|---:|---:|---:|
| CI to CO rising | 2.849317 | 0.705050 | 75.26% |
| CI to CO falling | 2.764117 | 0.668336 | 75.82% |
| CI to S3 rising | 3.191835 | 1.109294 | 65.25% |
| CI to S3 falling | 3.236930 | 1.146981 | 64.57% |

Ideal fixed-offpath LE predicts a 30.95% normalized delay reduction on carry,
whereas the width-only test suggests approximately 75%. The difference is not
a physically validated improvement: the trial changes drive widths while
keeping baseline gate/wire capacitances and geometry-dependent device areas.
With larger physical gates, upstream loading and area/power overhead may
reduce or erase the apparent benefit. The DRC/LVS-clean U6/U8 sized layout
remains the physically implemented optimization; carry-only sizing is an
exploratory design alternative.

## Phase IV handoff

| Task | Prototype evidence | Remaining sign-off limitation |
|---|---|---|
| 4.1 | CI-to-S leaf model and eight-stage carry-chain G/B/H/F | Global BCD critical path not established |
| 4.2 | Fixed-branch sizing; DRC/LVS-clean U6/U8 layout; carry-width trial | Carry trial is not a physical layout |
| 4.3 | C-PEX and experimental detailed RC extraction, topology verified; matched-cap sensitivity | Legacy substrate-capacitance accounting not physically validated |
| 4.4 | Saved SPICE comparisons, load sweep, leaf and four-bit chain | Instructional models; not process sign-off |

Phase IV prototype work has enough evidence to proceed to Phase III while
preserving these open limitations. After synthesis and STA, identify the
actual BCD critical path and relate it to the custom-cell study without
assuming that the custom ripple-chain topology is the synthesized topology.
