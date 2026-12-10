# Phase III — Semi-Custom ASIC Implementation (`top_bcd_adder`, sky130_fd_sc_hd)

4-bit BCD adder + 7-segment decoder, taken through Yosys synthesis → OpenROAD floorplan / PDN / place / route →
post-route STA → GDSII → DRC → LVS → gate-level simulation (CE2032 Final Project, Tasks 3.1–3.4).

* Full flow (needs the Phase I RTL one directory up): `ORFS=/path/to/OpenROAD-flow-scripts ./run_phase3.sh`
* RTL-free re-check of the shipped database: `ORFS=/path/to/OpenROAD-flow-scripts ./scripts/recheck.sh`
* Requires `yosys`, `openroad`, `iverilog`, and `pip install klayout`. Tool versions of the original run:
  Yosys 0.38, OpenROAD v2.0-17598, ORFS `sky130hd` platform (`tt_025C_1v80`).

## 1. Results (virtual clock 10 ns, 2 ns input/output delay)

| Task | Item | Result | Evidence |
|---|---|---|---|
| 3.1 | Yosys + ABC → sky130_fd_sc_hd | 43 cells, 274.0 µm², 0 sequential cells | `reports/synth_stat.rpt` |
| 3.1 | Timing constraints | virtual clock `vclk`, 10 ns, 0.25 ns uncertainty; ABC `-D 10000` | `constraints/top_bcd_adder.sdc` |
| 3.2 | Floorplan | die 46.175 × 46.175 µm (aspect 1.0); core 25.76 × 24.48 µm; utilization 40 % requested → 44 % achieved (row snapping) | `logs/pnr.log`, `reports/area.rpt` |
| 3.2 | PDN | met4/met5 core ring (1.6 µm), vertical met4 stripes (pitch 14 µm), met1 rails, 5 tap cells | `results/top_bcd_adder.def` |
| 3.3 | Place & route | global + detailed route, 0 DRT violations, 0 antenna violations, 659 µm wire, 286 vias | `logs/pnr.log`, `reports/antenna.rpt` |
| 3.3 | CTS | **not applicable** – purely combinational, no clock port (adapter row "Arithmetic Units" does not require CTS) | — |
| 3.4 | Post-route STA (OpenSTA + OpenRCX SPEF) | setup **+1.888 ns**, hold **+0.666 ns**, WNS = TNS = 0 | `reports/sta_setup.rpt`, `sta_hold.rpt` |
| – | Power (default activity) | ≈ 89 µW (81 % switching, leakage ≈ 0.1 nW) | `reports/power.rpt` |
| 2.5-style | KLayout DRC (sky130 BEOL deck) | **0 violations** | `logs/drc.log`, `reports/drc_klayout.lyrdb` |
| 2.5-style | KLayout LVS vs. post-route netlist | **netlists match** | `logs/lvs.log` |
| – | Gate-level sim, Phase I testbench | all PASS | `logs/gate_level_simulation.log` |

Notes on reading the numbers
* `reports/wns.rpt` / `tns.rpt` print `0.00` because OpenSTA clamps WNS/TNS to 0 when all slacks are positive.
  The real worst slacks are in `ws_setup.rpt` (1.89 ns) and `ws_hold.rpt` (0.67 ns).
* Worst setup path: `cin → seg[2]`, arrival 5.862 ns = 2.000 ns input delay + **3.862 ns** combinational delay
  (3× `maj3` carry ripple → correction → 7-seg decode). `cin → seg[3]` is second (slack 1.901 ns).
* Worst hold path: `cin → bcd_sum[0]`, slack +0.666 ns.

## 2. Independent re-check (`scripts/recheck.sh`)

`scripts/recheck.sh` uses the shipped files only (no RTL, P&R not repeated); the two RTL-based rows were run additionally with the Phase I files from the repo. Logs: `logs/recheck_*.log`, `logs/gate_level_exhaustive.log`.

| Check | Outcome |
|---|---|
| STA on `top_bcd_adder_pnr.v` + `top_bcd_adder.spef` + `.sdc` | setup +1.888 ns, hold +0.666 ns, 0 design-rule violators — identical to the flow's report |
| KLayout DRC on the GDS | 0 violations |
| KLayout LVS (GDS vs. CDL built from the post-route netlist) | netlists match |
| Exhaustive gate-level sim, `sim/tb_gl_exhaustive.v` (own reference model, no Phase I files) | 200 / 200 valid BCD vectors correct (sum, carry, 7-seg) |
| Re-synthesis of the repo RTL (`nos1012/ce2032-vlsi-bcd-adder`, commit `b4fb647`) with Yosys 0.38 + `scripts/synth.tcl` | 43 cells, 274.0 µm²; netlist **identical** to `results/top_bcd_adder_synth.v` (the P&R input) |
| Gate-level sim, repo Phase I testbench (`tb_top_bcd_adder.sv`) on the post-route netlist | PASS (directed cases, all 16 decoder inputs, 200 valid BCD combinations) |
| GDS | top cell `top_bcd_adder`, 46.175 × 46.175 µm = DEF die |

## 3. Timing margin and trade-offs

**Design-rule margins (post-route).** Max-slew limit 1.49 ns, worst slew 1.29 ns at `_49_/Y` (`xnor2_1`, fanout 8) → **0.20 ns margin**.
The output drivers (`o31ai_1`) drive the 33 fF load with ≈ 1.1 ns slew; max-cap margin on `_64_/Y` is ≈ 0.01 pF.
No violation is reported, but the margins are thin. This is the price of skipping `repair_design`.

**`repair_design` skipped on purpose.** In the original run it found 0 slew/cap/fanout violations but still up-sized
28 cells (274 → 542 µm², 86 % utilization, slack +2.75 ns). Skipping it keeps the area-optimised result above.
(This trade-off was measured in the original run and was not re-measured in the re-check.)

**Clock-period sweep** (`reports/sta_period_sweep.rpt`; same netlist + SPEF, no re-synthesis):

| Period | I/O budget 20 % of period: setup / hold slack | I/O budget 0: setup / hold slack |
|---|---|---|
| 10 ns | +1.888 / +0.666 | +5.888 / +0.666 |
| 8 ns | +0.688 / +0.566 | +3.888 / +0.566 |
| 7 ns | +0.088 / +0.516 | +2.888 / +0.516 |
| 6 ns | −0.512 / +0.466 | +1.888 / +0.466 |
| 5 ns | −1.112 / +0.416 | +0.888 / +0.416 |
| 4.5 ns | −1.412 / +0.391 | +0.388 / +0.391 |
| 4 ns | −1.712 / +0.366 | −0.112 / +0.366 |

* With a 20 % I/O budget the design closes down to ≈ 6.9 ns.
* With no I/O budget it closes down to ≈ 4.1 ns (3.862 ns path + 0.25 ns uncertainty), i.e. ≈ 240 MHz-equivalent for the
  in→out path. The 10 ns constraint therefore leaves a large margin; it was not tuned to the design.

**IR drop (hand estimate, not a tool result).** Power ≈ 89 µW at 1.8 V → ≈ 50 µA; assume 10× for worst-case activity ≈ 0.5 mA.
Each row (9 rows) is a 0.48 µm met1 rail strapped to met4 stripes at most ≈ 7 µm away: R ≈ 0.17 Ω/□ × 7 µm / 0.48 µm ≈ 2.5 Ω.
Even if the whole 0.5 mA flowed through one such segment the drop would be ≈ 1.2 mV (≈ 0.07 % of 1.8 V),
so the ring + stripe PDN is far from IR-drop limited. A tool-based PSM analysis was not completed (see §4).

## 4. Limitations — state these in the report

* **Tools:** the flow ran as Yosys + OpenROAD Tcl (`scripts/`), not through the OpenLANE wrapper.
  `config.json` is an OpenLANE 2 equivalent that has **not** been executed.
* **P&R not repeated in the re-check.** The GDS/DEF/SPEF come from the original run (OpenROAD v2.0-17598). The re-check
  verified STA, DRC, LVS and function on those files; it did not regenerate them.
* **Timing is I/O-to-I/O.** No registers, so a virtual clock with 2 ns input/output delays is used.
* **IR drop:** no PSM (`analyze_power_grid`) run; see the hand estimate in §3.
* **DRC/LVS decks** are the ORFS KLayout sky130 ports, not Magic/Netgen with the full sky130A PDK. The DRC deck runs the
  BEOL group only (standard cells are pre-verified). In LVS the substrate net `VNB` is kept separate from `VGND`
  (as extracted from the layout).
* **Placement density 0.55** was chosen after a small sweep (0.45–0.70); 0.50/0.60/0.65/0.70 left one li.3 spacing
  violation in the router output, 0.45 and 0.55 were clean.
* **RTL location:** `phase3/` and `phase1/` are sibling directories. The synthesis and gate-level scripts use RTL in `../phase1/`.
  `scripts/recheck.sh` does not need them.

Deliverables: `results/top_bcd_adder.gds`, `constraints/top_bcd_adder.sdc`, `config.json`, `scripts/`, `logs/`, `reports/`.
