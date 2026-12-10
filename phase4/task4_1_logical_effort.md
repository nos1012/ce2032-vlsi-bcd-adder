# Task 4.1 — Logical-Effort Model of the Critical Full-Adder Path

## Scope and path selection

The available custom cell is the 1-bit static-CMOS full adder in `phase2/full_adder_cmos.spice`. This analysis uses a sensitized **carry-in to sum** path; it is a candidate critical path, not an established global critical path. The path can be measured using an isolated CI transition:

```text
CI → U5: NAND(P, CI) → NPCI → U6: NAND(P, NPCI)
   → NP_NPCI → U8: NAND(NP_NPCI, NCI_NPCI) → S
```

`P = A xor B` is held at `1` to sensitize this three-stage path: U5 produces `not(CI)`, U6 produces `CI`, U7 remains at `1`, and U8 produces `not(CI)` at `S`. The `NPCI` net drives U6 and U9 as well as the off-path input of U7. This is the only internal branching point on the selected path.

The existing testbench reports `tpdf,S = 0.851 ns` for a CI transition, versus `0.417 ns` and `0.375 ns` for its measured carry transitions. These few transitions are not an exhaustive critical-path search.

## Reference gate assumptions

Logical effort uses the standard balanced unit-inverter reference:

```text
unit inverter: Wn = 1, Wp = 2    → Cin,inv = 3 (normalized width units)
NAND2 input:  Wn = 2, Wp = 2    → Cin,NAND2 = 4
```

Each NAND2 consequently has:

```text
gNAND2 = Cin,NAND2 / Cin,inv = 4/3
pNAND2 = 2
```

These are topology-normalized values for sizing. The current SCMOS layout has provisional equal-width devices (`WN = WP = 3 um`), rather than a balanced reference inverter. Task 4.2 will convert the normalized factors into revised widths and re-characterize them.

## Stage efforts

Let `CL` be the capacitance at output `S`, measured in the same units as gate-input capacitance. Let `h = CL / Cin,NAND2`; equivalently, if `lambda = CL / Cin,inv`, then `h = 3 lambda / 4`.

| Stage | Gate | `gi` | Total gate load | `bi` | `hi` | Stage effort `fi = gi bi hi` |
|---|---|---:|---|---:|---:|---:|
| 1 | U5 | 4/3 | U6 + U7 + U9 | 3 | 1 | 4 |
| 2 | U6 | 4/3 | U8 only | 1 | 1 | 4/3 |
| 3 | U8 | 4/3 | `CL` | 1 | `h` | `4h/3` |

The input branching at `CI` is an environmental source-load issue: `CI` also feeds U7 directly. It is not in the path branching product. If an upstream driver is included in the optimization boundary, its `CI` fan-out must be added as one more branching factor.

## Path logical, branching, electrical, and total effort

```text
G = product(gi) = (4/3)^3 = 64/27 = 2.370
B = product(bi) = 3 × 1 × 1 = 3
H = CL / Cin,U5 = CL / (4 Cin,inv / 3) = 3 lambda / 4 = h
F = G B H = (64/27) × 3 × h = (64/9)h = (16/3)lambda
```

After the actual endpoint load is extracted or specified, substitute it for `CL` to obtain a numerical path effort. For example, `CL = 16 Cin,inv` gives `H = 12`, `F = 85.33`, and target equal stage effort `f-hat = F^(1/3) = 4.40`. This equal-effort calculation assumes B stays fixed as sizes change; see the fixed-off-path-load sizing in `README.md`.

The topology parasitic delay to carry into Task 4.2 is:

```text
P = pU5 + pU6 + pU8 = 2 + 2 + 2 = 6.
```

## Boundary to the top-level BCD adder

The RTL BCD datapath has two 4-bit additions, correction detection, and a seven-segment decoder. A top-level logical-effort number requires a synthesized gate-level netlist and critical timing arc. The present model applies only to this selected leaf-cell path and is not a sign-off result.
