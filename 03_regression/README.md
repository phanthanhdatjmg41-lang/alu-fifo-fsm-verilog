# Better testbenches: ALU and FIFO regression with one command

This project upgrades the self-checking testbenches of the 32-bit ALU (week 1) and the 8-bit, 8-deep synchronous FIFO (week 2). Both now share the same structure: reusable check tasks, a reference model, seeded random tests, a log file and a final report. One script runs both designs and prints an overall `PASS` or `FAIL`.

## Quick start

Tool used: ModelSim - Intel FPGA Edition 10.5b (ships with Quartus Prime Lite 18.1). Run from this folder in PowerShell:

```powershell
.\run_all.ps1                 # run ALU and FIFO with a random seed
.\run_all.ps1 -Seed 5         # repeat a run with a given seed
.\run_all.ps1 -Mutate         # also inject 6 bugs; each one must be caught
```

Example output:

```
ALU  : PASS
FIFO : PASS
OVERALL: PASS
```

A full run with fault injection (`.\run_all.ps1 -Mutate`):

![run_all output](docs/run_all.png)

If PowerShell refuses to run the script, use `powershell -ExecutionPolicy Bypass -File .\run_all.ps1`.

To run one testbench by hand:

```powershell
vlib work
vlog rtl\alu.v tb\alu_tb.v
vsim -c alu_tb +SEED=42 -do "run -all; quit -f"
```

Plusargs: `+SEED=<n>` sets the random seed (default 1), `+N=<n>` sets the number of random tests (default 500 for the ALU, 2000 for the FIFO).

## What changed from weeks 1 and 2

| Feature | Before | Now |
|---|---|---|
| Random seed | Simulator default, same every run | `+SEED`, printed in the report, so a failure can be reproduced |
| Expected values (ALU) | Case statement inside the loop | Reusable `model` function and `check_rand` task |
| Random FIFO traffic | 50/50 read and write only | Three modes (balanced, write-heavy, read-heavy) so the FIFO often fills and empties |
| Output | PASS/FAIL printed to the screen | Every check logged to `logs/*.log`; the screen shows only failures |
| Summary | One total line | Seed, per-operation counts (ALU), scenario counters (FIFO), `RESULT: PASS/FAIL` |
| Running | Several manual commands | `run_all.ps1`, one command for both designs |

## Testbench structure

Both testbenches follow the same layers:

1. **Frame**: DUT instance and signals.
2. **Stimulus**: the `initial` block drives inputs (the FIFO also has a clock and reset).
3. **Self-check**: compare with `===` against an expected value, count passes and failures. `===` also fails on `x`.
4. **Tasks**: `check` (ALU) and `cycle` (FIFO) hold the comparison logic in one place.
5. **Reference model**: `model` function (ALU); an array with never-wrapping write and read counters (FIFO).
6. **Log and report**: `$fopen`/`$fdisplay`, a `report` task, and the final `RESULT:` line that the script reads.

### ALU (`tb/alu_tb.v`)

- 11 directed tests: add overflow to zero, subtract wrap-around, equal operands, unused `op`, and `result = 80000000` (only bit 31 set).
- 500 random tests: random `a`, `b` and `op` (0 to 7, so unused ops are covered). One test in eight forces `a = b` so `zero` is exercised.
- The report shows how many checks ran for each operation.

### FIFO (`tb/fifo_tb.v`)

- Directed cases from week 2: underflow, fill to full, overflow, drain in order, simultaneous read and write while full and while empty.
- 2000 random cycles in blocks of 100 that rotate through three traffic modes.
- Scenario counters in the report: cycles with `full`, with `empty`, write while full (overflow), read while empty (underflow), and simultaneous read and write. A run with a counter at 0 would mean that case was never tested.

## Fault injection

`run_all.ps1 -Mutate` copies the RTL to `build/`, applies one change, runs the matching testbench and expects `FAIL`. The original RTL is never modified.

| Design | Injected bug | Result |
|---|---|---|
| ALU | XOR replaced by OR | caught |
| ALU | SUB replaced by ADD | caught |
| ALU | `zero` ignores bit 31 | caught |
| FIFO | write guard removed (`wr_en` instead of `wr_en && !full`) | caught |
| FIFO | read guard removed (`rd_en` instead of `rd_en && !empty`) | caught |
| FIFO | `full` uses `==` instead of `!=` on the wrap bit | caught |

The "zero ignores bit 31" bug was missed by the random tests at first: it only shows when the result is exactly `80000000`. Adding the two directed `80000000` tests fixed it. This is why the testbenches keep both directed and random cases.

## Project layout

| Path | Content |
|---|---|
| `rtl/alu.v`, `rtl/fifo.v` | Designs, copied unchanged from `01_alu` and `02_fifo` |
| `tb/alu_tb.v`, `tb/fifo_tb.v` | Upgraded testbenches |
| `run_all.ps1` | Runs both designs and the optional fault injection |
| `logs/` | Per-run logs (`alu.log`, `fifo.log`), created by the testbenches |
| `build/` | Temporary buggy RTL copies, created by `-Mutate` |
| `docs/` | Notes and screenshots |

## Limitations

- Simulation only; no coverage tool is used, so the FIFO scenario counters are the only coverage measure.
- The reference model is written in the same style as the RTL, so a misunderstanding of the spec could appear in both. The directed ALU tests use hand-calculated values to reduce that risk.
- `run_all.ps1` expects ModelSim at `C:\intelFPGA_lite\18.1\modelsim_ase\win32aloem`; change `$ms` at the top of the script if it is installed elsewhere.
- Plain Verilog only, so it runs in ModelSim ASE (no SystemVerilog classes or constrained random).
