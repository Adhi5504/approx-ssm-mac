# Approximate Static Segmented MAC (Verilog)

A parameterised 8-bit **approximate multiply-accumulate (MAC) unit** based on the
Static Segment Method (SSM), compared against an exact MAC for accuracy and logic size.

## Idea
Each N-bit operand is cut down to an M-bit segment:

- if the upper (N − M) bits are all zero → keep the **low** M bits (exact)
- otherwise → keep the **high** M bits and remember a shift of N − M

So a small **M × M multiplier** replaces the full N × N one (4×4 instead of 8×8 for M = 4).
The product is shifted back by 0, N − M or 2(N − M) and added into a 20-bit accumulator.
Small operands stay exact; large operands lose their low bits (truncation error).

Reference: S. Narayanamoorthy et al., "Energy-Efficient Approximate Multiplication for
Digital Signal Processing and Classification Applications", IEEE TVLSI, 2015.

## Files
```
rtl/ssm_mac.v        SSM MAC (parameters N, M, ACC)
rtl/exact_mac.v      Exact MAC baseline
tb/tb_mac.v          Directed tests + 10,000 random vectors + 16-term dot product (ER, MED, MRED)
syn_yosys/*.ys       Yosys synthesis scripts (exact, M = 4, M = 6)
syn_yosys/*_gl.v     Gate-level netlists
syn_yosys/tb_eq.v    Gate-level vs RTL equivalence testbench (20,000 random cycles)
syn_yosys/*.txt      Cell counts, CMOS transistor estimate, logic depth
```

## Run
Simulation (Icarus Verilog):
```
iverilog -o mac tb/tb_mac.v rtl/ssm_mac.v rtl/exact_mac.v
vvp mac
```
For M = 6: `iverilog -P tb_mac.M=6 -o mac tb/tb_mac.v rtl/*.v`

Synthesis (Yosys, run from a folder holding `ssm_mac.v` and `exact_mac.v`):
```
yosys -q ssm4.ys
```

## Results

Accuracy (10,000 random 8-bit products):

| | M = 4 | M = 6 |
|---|---|---|
| Error rate | 97.9 % | 80.1 % |
| Mean error distance | 1731.9 | 280.9 |
| **MRED** | **14.88 %** | **1.59 %** |
| Max relative error | 70.5 % | 8.75 % |

Logic size (Yosys `synth -flatten` + `abc -g cmos2`, generic NAND/NOR/NOT gates):

| Design | Total cells | Flip-flops | Est. CMOS transistors | Logic depth | MRED |
|---|---|---|---|---|---|
| Exact MAC | 1009 | 20 | 3634 | 47 | 0 |
| SSM MAC, M = 4 | **506 (−49.9 %)** | 20 | 1796 | 52 | 14.88 % |
| SSM MAC, M = 6 | 852 (−15.6 %) | 20 | 3190 | 51 | 1.59 % |

Each gate-level netlist matched its RTL over 20,000 random cycles (0 mismatches).

**Trade-off:** M = 4 halves the logic but the segment mux and shifter make the longest
path about 10 % deeper. M = 6 keeps the error under 2 % with a 16 % gate saving.

Note: these are generic-gate counts from Yosys, not standard-cell area or power numbers.

## Author
Adithyaa J — B.E. Electrical and Electronics Engineering
