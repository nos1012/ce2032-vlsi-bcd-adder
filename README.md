# 4-Bit BCD Adder with 7-Segment Decoder (CE2032 VLSI Design)

[![Phase I: RTL Verification](https://img.shields.io/badge/Phase%20I-PASS%20(100%25)-brightgreen.svg)]()
[![Phase II: DRC & LVS](https://img.shields.io/badge/Phase%20II-Clean%20(0%20DRC%20%7C%20LVS%20Match)-brightgreen.svg)]()
[![Target PDK](https://img.shields.io/badge/Technology-SCMOS%20%2F%20SkyWater%20130nm-blue.svg)]()

This repository contains the complete design and verification artifacts for a **4-bit Binary-Coded Decimal (BCD) Adder with an integrated 7-Segment Display Decoder**, developed as part of the **CE2032 VLSI Design** course at Vietnam-Korea University of Information and Communication Technology (VKU).

---

## 📌 Project Overview & Architecture

The design performs decimal-safe addition of two 4-bit BCD operands ($A + B + Cin$) and converts the resulting decimal ones digit directly into common-cathode 7-segment display signals, eliminating software conversion overhead.

```mermaid
graph LR
    A("Input A [3:0]") --> ADDER1
    B("Input B [3:0]") --> ADDER1
    CIN("Carry In") --> ADDER1

    ADDER1["Block 1: Raw 4-Bit Adder<br/>(adder_4bit)"]
    CORRECT_LOGIC{"Block 2: Correction Detector<br/>(raw_sum > 9 or raw_cout = 1)"}
    ADDER2["Block 3: Correction Adder<br/>(adder_4bit)"]
    DECODER["Block 4: 7-Segment Decoder<br/>(decoder_7seg)"]

    ADDER1 -- "raw_sum[3:0]" --> CORRECT_LOGIC
    ADDER1 -- "raw_cout" --> CORRECT_LOGIC
    ADDER1 -- "raw_sum[3:0]" --> ADDER2
    CORRECT_LOGIC -- "correct_flag (+6 or +0)" --> ADDER2
    ADDER2 -- "bcd_sum[3:0]" --> DECODER
    ADDER1 -- "raw_cout" --> CARRY_OR["Decimal Carry Logic"]
    ADDER2 -- "correction_cout" --> CARRY_OR
    CARRY_OR -- "bcd_cout" --> BCD_COUT("Decimal Carry Out")
    DECODER -- "seg[6:0]" --> LED("7-Segment Display")
```

---

## 📂 Repository Structure

The project integrates both Front-End RTL design and Full-Custom Leaf-Cell layout in a unified structure:

```text
ce2032-vlsi-bcd-adder/
├── README.md                      # Project documentation and quick-start guide
│
├── 📁 phase1/                     # Phase I: Front-End RTL & Verification
│   ├── adder_4bit.sv              # 4-bit unsigned binary adder
│   ├── correction_logic.sv        # BCD correction detector (raw_sum > 9 | raw_cout)
│   ├── decoder_7seg.sv            # BCD to 7-segment active-high decoder
│   ├── top_bcd_adder.sv           # Integrated top-level module
│   ├── tb_top_bcd_adder.sv        # Automated self-checking testbench
│   ├── phase1_combined.sv          # Optional single-file RTL alternative
│   ├── phase1_simulation.log      # Log proving 200/200 test cases PASS
│   └── bcd_adder_waveform.vcd     # Value Change Dump waveform for GTKWave
│
└── 📁 phase2/                     # Phase II: Full-Custom Leaf-Cell Layout (1-Bit Full Adder)
    ├── README.md                  # Detailed Phase II report and characterization
    ├── run_phase2.sh              # 1-Click test script (Ngspice + Magic DRC/PEX + Netgen LVS)
    ├── full_adder_cmos.spice      # Transistor schematic netlist (9 NAND2 gates, 36 FETs)
    ├── full_adder_cmos_tb.cir     # Pre-layout Ngspice testbench (truth-table & delays)
    ├── full_adder_pex_tb.cir      # Post-layout Ngspice testbench with extracted parasitics
    ├── nand2_euler.mag            # SCMOS polygon layout for standalone NAND2 tile
    ├── full_adder.mag             # Assembled 1-bit full adder polygon layout
    ├── create_nand2_euler.tcl     # Magic layout generator script for NAND2
    ├── create_full_adder_layout.tcl # Magic layout generator script for Full Adder
    ├── full_adder.spice           # Extracted SPICE netlist for LVS comparison
    ├── full_adder_pex.spice       # Extracted SPICE netlist with RC parasitics (PEX)
    ├── phase2_magic.log           # Magic batch run log confirming 0 DRC errors
    └── phase2_lvs.log             # Netgen log confirming 100% netlist & device match
```

---

## 🚀 Quick Start Guide

### 1. Clone the Repository
```bash
git clone https://github.com/nos1012/ce2032-vlsi-bcd-adder.git
cd ce2032-vlsi-bcd-adder
```

---

### 2. Run Phase I: Front-End RTL Simulation (Icarus Verilog + GTKWave)

**Prerequisites:** `iverilog`, `vvp`, `gtkwave`.

#### On Windows (PowerShell) / Linux:
```bash
# Compile and run simulation
cd phase1
iverilog -g2012 -s tb_top_bcd_adder -o bcd_adder_test.vvp \
  adder_4bit.sv correction_logic.sv decoder_7seg.sv top_bcd_adder.sv tb_top_bcd_adder.sv
vvp bcd_adder_test.vvp

# Open waveforms in GTKWave
gtkwave bcd_adder_waveform.vcd
```

Alternatively, compile `phase1_combined.sv` with `tb_top_bcd_adder.sv` in place of the four individual RTL files. Do not compile both RTL alternatives together.

**Verification Results:**
- 4 directed boundary cases tested (`3+4+0=7`, `5+5+0=10`, `9+9+1=19`, and invalid decoder code `12`).
- Exhaustive sweep of **all 200 valid BCD combinations** ($A \in [0,9], B \in [0,9], Cin \in \{0,1\}$): **100% PASS** with zero assertion errors.

---

### 3. Run Phase II: Full-Custom Layout Verification (1-Click Run)

**Prerequisites:** Ubuntu / Linux environment with `magic` (≥ 8.3), `netgen` / `netgen-lvs` (≥ 1.5), and `ngspice`.

```bash
cd phase2
chmod +x run_phase2.sh
./run_phase2.sh
```

This single script automatically runs all 4 physical verification stages:
1. **Pre-layout Ngspice Simulation**: Verifies truth table and basic transient switching.
2. **Magic DRC & Extraction**: Verifies design rules for `nand2_euler` and `full_adder`, then extracts both LVS and PEX netlists (`lambda=0.5`).
3. **Netgen LVS**: Graph-matching comparison between schematic and extracted physical layout.
4. **Post-layout Ngspice Simulation**: Evaluates transient propagation delays with extracted layout parasitics.

### Run all four phases on Ubuntu

From the repository root, point `ORFS` to the installed OpenROAD-flow-scripts
checkout with the `sky130hd` platform, then run:

```bash
ORFS=/path/to/OpenROAD-flow-scripts python3 run_project.py
```

The runner requires Icarus Verilog, Ngspice, Magic/SCMOS, Netgen LVS, Yosys,
OpenROAD and the Python `klayout` package. See [Phase III](phase3/README.md)
for the original tool versions. The runner creates fresh phase I–III results
in `project_runs/run-*`, passes the newly extracted Phase II C-PEX baseline
to Phase IV, and records the Phase IV output location in `phase4.log`.
A failed tool or check stops the run with a nonzero exit status.

### 4. Phase IV: Logical Effort and Post-Layout Characterization

See [Phase IV documentation](phase4/README.md) for the analytical derivations,
DRC/LVS-clean sized full-adder layout, extracted transient simulations,
four-bit carry-chain tests, and RC extraction diagnostics.

The [Phase III post-route STA](phase3/reports/sta_setup.rpt) reports
`cin` to `seg[2]` as the worst setup path under the documented I/O constraints.
Phase IV characterizes the separate custom Full Adder layout. Detailed RC
extraction and width-only carry sizing remain diagnostic experiments.

---

## 📊 Summary of Phase Verification Results

| Milestone | Deliverables | Verification Tool | Status / Metric |
| :--- | :--- | :--- | :--- |
| **Phase I** | Synthesizable RTL, Top Module, Testbench | Icarus Verilog, GTKWave | **PASS**: 200/200 BCD vectors + 4 directed cases |
| **Phase II** | 1-bit Full Adder Custom Layout (`.mag`) | Magic VLSI (SCMOS) | **0 DRC Errors** (NAND2 & Full Adder) |
| **Phase II** | Schematic vs Layout Netlist Matching | Netgen LVS | **Circuits match uniquely** (36 FETs, 23 Nets, 0 Property Errors) |
| **Phase II** | Post-Layout Transient Timing (PEX) | Ngspice (LEVEL=1) | $t_{pdr, S} = 0.505\text{ ns}, t_{pdf, S} = 0.851\text{ ns}$<br/>$t_{pdr, CO} = 0.417\text{ ns}, t_{pdf, CO} = 0.375\text{ ns}$ |

---

## 👥 Authors & Academic Context
- **Course:** CE2032 — Very Large-Scale Integration (VLSI) Design
- **Institution:** Faculty of Computer Engineering and Electronics, Vietnam-Korea University of Information and Communication Technology (VKU)
- **Target Technology:** SkyWater 130 nm (`sky130_fd_sc_hd`) / SCMOS scalable rules ($\lambda = 0.5\ \mu\text{m}$)
