# ce2032-vlsi-bcd-adder
RTL design and physical implementation of a 4-bit BCD Adder with 7-Segment Decoder

## Block diagram

```mermaid
graph LR
    A("Input A [3:0]") --> ADDER1
    B("Input B [3:0]") --> ADDER1
    CIN("Carry In") --> ADDER1

    ADDER1["Block 1: Raw Adder<br/>(adder_4bit)"]
    CORRECT_LOGIC{"Block 2: Correction Logic<br/>(raw_sum > 9 or raw_cout = 1)"}
    ADDER2["Block 3: Correction Adder<br/>(adder_4bit)"]
    DECODER["Block 4: 7-Segment Decoder<br/>(decoder_7seg)"]

    ADDER1 -- "raw_sum[3:0]" --> CORRECT_LOGIC
    ADDER1 -- "raw_cout" --> CORRECT_LOGIC
    ADDER1 -- "raw_sum[3:0]" --> ADDER2
    CORRECT_LOGIC -- "correct_flag (add 6 or 0)" --> ADDER2
    ADDER2 -- "bcd_sum[3:0]" --> DECODER
    ADDER1 -- "raw_cout" --> CARRY_OR["Decimal Carry Logic"]
    ADDER2 -- "correction_cout" --> CARRY_OR
    CARRY_OR -- "bcd_cout" --> BCD_COUT("Decimal Carry Out")
    DECODER -- "seg[6:0]" --> LED("7-segment display")
```

`correct_flag` selects the correction operand for the second adder: `4'd6` when
the raw binary sum is not a valid BCD digit, otherwise `4'd0`. `bcd_cout` is
`raw_cout | correction_cout`, the carry into the decimal tens digit.

## Simulation and waveform viewing

The self-checking testbench validates these directed cases before exhaustively
testing all 200 valid BCD input combinations (`A` and `B` from 0 to 9, with
`Cin` equal to 0 or 1):

1. `3 + 4 + 0 = 7`
2. `5 + 5 + 0 = 10` (BCD correction)
3. `9 + 9 + 1 = 19` (maximum input case)
4. Invalid BCD value `12` to the 7-segment decoder (all segments off)

Compile and run with Icarus Verilog:

```powershell
iverilog -g2012 -s tb_top_bcd_adder -o bcd_adder_test.vvp adder_4bit.sv correction_logic.sv decoder_7seg.sv top_bcd_adder.sv tb_top_bcd_adder.sv
vvp bcd_adder_test.vvp
```

The simulation writes `bcd_adder_waveform.vcd`. Open it in GTKWave:

```powershell
gtkwave bcd_adder_waveform.vcd
```

For debugging, inspect `a`, `b`, `cin`, `bcd_sum`, `bcd_cout`, `seg`, and the
internal signals `raw_sum`, `raw_cout`, `correct_flag`, `correction_value`, and
`correction_cout` under `dut`.

## Phase II: full-custom leaf-cell layout

Phase II uses a transistor-level 1-bit Full Adder as the custom arithmetic
leaf cell. Its static-CMOS NAND2 topology, provisional sizing, and 8-vector
Ngspice test are documented in [`phase2/README.md`](phase2/README.md). The
standalone SCMOS NAND2 and the assembled nine-gate Full Adder layouts are
[`phase2/nand2_euler.mag`](phase2/nand2_euler.mag) and
[`phase2/full_adder.mag`](phase2/full_adder.mag), respectively. Both have
reported zero Magic DRC errors.

The SPICE netlist and testbenches are in `phase2/full_adder_cmos.spice`,
`phase2/full_adder_cmos_tb.cir`, and `phase2/full_adder_pex_tb.cir`. Magic
generators for the NAND2 and parent Full Adder cells are in
`phase2/create_nand2_euler.tcl` and `phase2/create_full_adder_layout.tcl`.
Extraction (`lambda=0.5`), Netgen LVS (`Circuits match uniquely.`, 36 devices,
23 nets, 0 property errors), and post-layout Ngspice verification are complete
via `phase2/run_phase2.sh`; the sizing and LEVEL=1 simulation models remain
provisional.
