# 32-bit ALU with a self-checking testbench

A small combinational 32-bit ALU written in Verilog, verified by a self-checking testbench that prints PASS/FAIL for every check and a final summary.

## Design

```mermaid
flowchart LR
    a["a [31:0]"] --> alu
    b["b [31:0]"] --> alu
    op["op [2:0]"] --> alu
    alu["alu (combinational)"] --> result["result [31:0]"]
    alu --> zero["zero"]
```

### Ports

| Port | Dir | Width | Description |
|---|---|---|---|
| `a` | in | 32 | First operand |
| `b` | in | 32 | Second operand |
| `op` | in | 3 | Operation select |
| `result` | out | 32 | Result of the selected operation |
| `zero` | out | 1 | `1` when `result` is all zeros |

### Operations

| `op` | Operation | Expression |
|---|---|---|
| `000` | ADD | `a + b` (carry out is discarded) |
| `001` | SUB | `a - b` (wraps around modulo 2^32) |
| `010` | AND | `a & b` |
| `011` | OR | `a \| b` |
| `100` | XOR | `a ^ b` |
| `101`, `110`, `111` | unused | `result = 0` |

## Verification

`tb/alu_tb.v` is self-checking:

- A `check` task applies the inputs, waits 10 ns, and compares `result` and `zero` against an expected value using `===` (so `x` values fail the check).
- **9 directed tests**: normal cases and corner cases (add overflow to zero, subtract wrap-around, equal operands, XOR of identical values, unused `op`).
- **200 random tests**: random `a`, `b` and `op` (ADD to XOR), compared against a reference model written inside the testbench.
- The testbench ends with a summary line and either `ALL TESTS PASSED` or `SOME TESTS FAILED`.

Result with the correct design: `TOTAL: 209 passed, 0 failed`.

### Fault injection

To confirm the testbench can actually catch bugs, XOR was deliberately changed to OR (`a | b`) in `rtl/alu.v`. Result: `TOTAL: 165 passed, 44 failed`, `SOME TESTS FAILED`. The change was then reverted.

### Waveform

The first 100 ns of the simulation (the 9 directed tests followed by the first random test):

![ALU waveform](docs/alu_wave.png)

## How to run

Tool used: ModelSim - Intel FPGA Edition 10.5b (ships with Quartus Prime Lite 18.1).

Run from the project folder (create the work library once with `vlib work`):

```
vlib work
vlog rtl/alu.v tb/alu_tb.v
vsim -c alu_tb -do "run -all; quit"
```

To open the waveform in the ModelSim GUI:

```
vsim -voptargs=+acc alu_tb -do tb/wave.do
```

If a "finish" dialog appears at the end of the run, click **No** to keep the simulation open.

## Project layout

| Path | Content |
|---|---|
| `rtl/alu.v` | ALU design |
| `tb/alu_tb.v` | Self-checking testbench |
| `tb/wave.do` | ModelSim script that adds the waveform signals |
| `docs/alu_wave.png` | Waveform screenshot |
| `alu.qpf`, `alu.qsf` | Quartus Prime project files |

## Limitations

- No carry or overflow flags, no shift or compare operations.
- Random tests use the simulator's default seed, so every run is identical.
- Simulation only; the design has not been timing-analysed or tested on hardware.
