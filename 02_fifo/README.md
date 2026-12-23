# Synchronous FIFO and sequence-detector FSM with self-checking testbenches

Two small Verilog designs, each verified by a self-checking testbench that prints PASS/FAIL and a final summary:

- **FIFO**: 8-bit wide, 8-deep synchronous FIFO with `full` / `empty` flags and simultaneous read and write.
- **Sequence detector**: detects the bit pattern `1011` (overlapping allowed), written twice: as a **Mealy** and as a **Moore** FSM.

## FIFO

### Design

The FIFO uses a memory array and two pointers, `wptr` and `rptr`. Each pointer is one bit wider than the address (`AW + 1` bits). The lower `AW` bits select the memory cell, and the extra top bit counts how many times the pointer has wrapped around.

- `empty` = both pointers are equal (same cell, same lap).
- `full` = the top bits differ and the lower bits are equal (same cell, write pointer is one lap ahead).

A write while full, or a read while empty, is ignored.

```mermaid
flowchart LR
    wdata["wdata"] --> fifo
    wr["wr_en"] --> fifo
    rd["rd_en"] --> fifo
    fifo["fifo (mem + wptr + rptr)"] --> rdata["rdata"]
    fifo --> full["full"]
    fifo --> empty["empty"]
```

### Parameters and ports

| Name | Dir | Width | Description |
|---|---|---|---|
| `WIDTH` | param | - | Data width, default 8 |
| `AW` | param | - | Address width, depth = 2^AW, default 3 (8 entries) |
| `clk` | in | 1 | Clock, rising edge |
| `rst_n` | in | 1 | Asynchronous reset, active low |
| `wr_en` | in | 1 | Write request |
| `wdata` | in | WIDTH | Data to write |
| `rd_en` | in | 1 | Read request |
| `rdata` | out | WIDTH | Data read, registered, updates one clock after a read |
| `full` | out | 1 | `1` when all entries are used |
| `empty` | out | 1 | `1` when no entries are stored |

### Verification

`tb/fifo_tb.v` is self-checking. A `cycle(w, r, d)` task drives one clock cycle and then compares the DUT against a reference model kept in the testbench (a plain array plus integer write/read counters that never wrap). Every cycle it checks `full`, `empty`, and `rdata` whenever a read really happened. Comparisons use `===`, so an unknown value (`x`) also fails.

Directed corner cases:

- Empty right after reset.
- Read while empty (underflow), twice.
- Write 8 entries until `full`.
- Write while full (overflow): old data must not be overwritten.
- Read all 8 entries in order, ending `empty`.
- Read again while empty.
- Simultaneous read and write in the middle, while full (only the read happens) and while empty (only the write happens).

After the directed cases, 2000 random cycles (random `wr_en`, `rd_en`, `wdata`) are run.

Result with the correct design: `TOTAL: 2052 passed, 0 failed`, `ALL TESTS PASSED`.

### Fault injection

In `rtl/fifo.v`, the write guard was removed: `wire do_wr = wr_en && !full;` became `wire do_wr = wr_en;`, so a write while full overwrites data. Result: `TOTAL: 1376 passed, 676 failed`, `SOME TESTS FAILED`. The first failure appears in the overflow case (`full` stays `0` while the model expects `1`). The change was then reverted.

### Waveform

Underflow reads, 8 writes until `full`, overflow writes (`FF`, `EE` are ignored), and the 8 reads that drain the FIFO (100 ns to 320 ns of the simulation):

![FIFO waveform](docs/fifo_wave.png)

Simultaneous read and write (about 320 ns to 560 ns): in the middle of the FIFO both happen in the same cycle (`wdata` 20 to 23 are written while `rdata` returns older entries); when the FIFO is full only the read takes effect (`77`, `78` are not stored); when it is empty only the write takes effect (`55`).

![FIFO simultaneous read and write waveform](docs/fifo_wave_rw.png)

## Sequence detector (1011)

### Design

Both versions detect `1011` in a serial bit stream, one bit per clock, and allow overlapping matches (for example `1011011` contains two matches).

| State | Meaning |
|---|---|
| `S0` | No useful bits seen |
| `S1` | Seen `1` |
| `S2` | Seen `10` |
| `S3` | Seen `101` |
| `S4` | Seen `1011` (Moore only) |

- **Mealy** (`seq_det_mealy`, 4 states): `detect = (state == S3) && in`. The output depends on the state and the current input, so it rises in the same cycle the last bit arrives.
- **Moore** (`seq_det_moore`, 5 states): `detect = (state == S4)`. The output depends only on the state, so it rises one clock cycle later.

Both use the usual three-part structure: a state register (clocked, asynchronous active-low reset), a combinational next-state block (`case`), and an output assignment.

### Ports (both modules)

| Port | Dir | Description |
|---|---|---|
| `clk` | in | Clock, rising edge |
| `rst_n` | in | Asynchronous reset, active low |
| `in` | in | Serial input bit |
| `detect` | out | `1` when `1011` has been detected |

### Verification

`tb/seq_det_tb.v` instantiates both FSMs on the same input. The reference model is a 4-bit shift register `hist` holding the last four input bits. A `send(b)` task drives one bit and checks both outputs at the right moment:

- Mealy is checked right after the input changes (before the clock edge): expected `{hist[2:0], b} == 4'b1011`.
- Moore is checked right after the clock edge: expected `hist == 4'b1011` with the updated history.

Directed cases: a plain `1011`; overlapping `1011011`; near misses (`1010`, `1001`, `111`); and a reset in the middle of a pattern (`101`, reset, `1` must not detect, then a full `1011` after the reset must). After that, 1000 random bits are sent.

Result with the correct design: `TOTAL: 2044 passed, 0 failed`, `All tests passed`.

### Fault injection

Three bugs were injected one at a time and then reverted:

| Bug | Change | Result |
|---|---|---|
| A (Mealy) | In `S3`, on input `0` go to `S0` instead of `S2` | `2032 passed, 12 failed` |
| B (Moore) | In `S4`, on input `0` go to `S0` instead of `S2` (breaks overlapping matches) | `2035 passed, 9 failed` |
| C (Mealy output) | `detect = (state == S3)`, dropping the `&& in` term | `1963 passed, 81 failed` |

All three were caught.

### Waveform

Input starts `1011011`. Mealy `detect` is high in the cycle of the last bit; Moore `detect` rises one cycle later. The two matches (`1011` and the overlapping one) appear as two pulses on each output. The short extra Mealy pulse near 115 ns is not a detection: the FSM has just entered `S3` while `in` still holds the previous `1`, and `in` changes again before the testbench samples the output. This is normal for a Mealy output whose input changes off the clock edge.

![Sequence detector waveform](docs/seq_det_wave.png)

## How to run

Tool used: ModelSim - Intel FPGA Edition 10.5b (ships with Quartus Prime Lite 18.1).

Run from the project folder (create the work library once with `vlib work`):

```
vlib work
vlog rtl/fifo.v tb/fifo_tb.v
vsim -c fifo_tb -do "run -all; quit"

vlog rtl/seq_det.v tb/seq_det_tb.v
vsim -c seq_det_tb -do "run -all; quit"
```

To open the waveforms in the ModelSim GUI:

```
vsim -voptargs=+acc fifo_tb -do tb/wave.do
vsim -voptargs=+acc seq_det_tb -do tb/wave_seq.do
```

If a "finish" dialog appears at the end of the run, click **No** to keep the simulation open.

## Project layout

| Path | Content |
|---|---|
| `rtl/fifo.v` | FIFO design |
| `rtl/seq_det.v` | Mealy and Moore sequence detectors |
| `tb/fifo_tb.v` | Self-checking FIFO testbench |
| `tb/seq_det_tb.v` | Self-checking sequence-detector testbench |
| `tb/wave.do`, `tb/wave_seq.do` | ModelSim scripts that add the waveform signals |
| `docs/fifo_wave.png`, `docs/fifo_wave_rw.png`, `docs/seq_det_wave.png` | Waveform images |
| `fifo.qpf`, `fifo.qsf` | Quartus Prime project for the FIFO |
| `seq_det.qpf`, `seq_det.qsf` | Quartus Prime project for the detector (top level: `seq_det_mealy`) |

All waveform images are screenshots from the ModelSim Wave window.

## Limitations

- The FIFO has a single clock domain (no asynchronous FIFO), no almost-full / almost-empty flags, and no error flags for overflow or underflow; those requests are silently ignored.
- `rdata` is registered, so read data appears one clock after `rd_en`.
- The random tests use the simulator's default seed, so every run is identical.
- Simulation only; the designs have not been timing-analysed or tested on hardware.
