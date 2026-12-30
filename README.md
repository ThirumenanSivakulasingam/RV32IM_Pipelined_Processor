# RV32IM Pipelined Processor

A 32-bit, five-stage, in-order RISC-V processor (RV32I + M) in Verilog, with L1 instruction and data caches, forwarding, load-use stalls and branch flushing.

Personal repository of Thirumenan S. It grew out of a group project for CO502 Advanced Computer Architecture, University of Peradeniya. The group's own repository is separate.

![Pipeline](docs/images/architecture.png)

**Read the full report:** [docs/report.md](docs/report.md)

## Setup, once

1. Install Icarus Verilog and Python 3. Tick "Add to PATH" in both installers.
2. In VS Code choose File > Open Folder and open this folder.
3. Install GTKWave, or use the one that comes with Icarus Verilog for Windows, and add its `bin` folder to PATH.
4. Check the tools in a terminal: `iverilog -V` and `python --version`.

## Run a program

    python scripts/run.py programs/hazards/demo.s

GTKWave opens by itself with the useful signals. Add `--no-wave` to skip it.

Or open a `.s` file and press Ctrl+Shift+B. Results go to `build/<program>/`:

| File | Content |
|---|---|
| `waves.vcd` | the waveform |
| `pipeline.txt` | the instruction in each stage, cycle by cycle |
| `program.lst` | address, machine code and source |
| `run.log` | final registers |

## Run every test

    python scripts/test_all.py

The summary is saved in `evidence/logs/summary.txt`.

## Folders

    rtl/            the processor
      fetch/ decode/ execute/ memory/ writeback/ pipeline/ hazard/
      register_file.v   rv32im_core.v (top level)
    assembler/      assembler.py, assembly to hex
    programs/       baseline/ (with NOPs, Part 3)   hazards/ (no NOPs, Part 4)
    testbench/      unit/ (one per module)   integration/tb_cpu.v   fixtures/
    scripts/        run.py, test_all.py, cpu.gtkw (signal list for GTKWave)
    evidence/       logs and waveforms for the report
    docs/           report and architecture drawing
    build/          generated, not in git

## Reading the demo waveform

Cycle n starts at 15 + 10n ns.

| Time (ns) | Cycle | What to see |
|---|---|---|
| 25 to 85 | 1 to 6 | first I-cache miss, `stage_IF` shows `wait` |
| 115 | 10 | `addi x2, x1, 3` in EX, `fwdA_sel = 01`: x1 forwarded from MEM |
| 125 | 11 | `add x3, x1, x2` in EX, `fwdA_sel = 10` (WB), `fwdB_sel = 01` (MEM) |
| 145 to 225 | 13 to 20 | `sw` misses, `dcache_miss = 1`, `stage_MEM` holds `sw` |
| 245 | 23 | `load_use_stall = 1`: `lw` in EX, `add` waits in ID |
| 255 | 24 | the bubble is in EX |
| 265 | 25 | `add` in EX takes the loaded value from WB |
| 275 | 26 | `beq` taken: `pc_src = 1`, `ifid_flush = 1`, `idex_flush = 1` |
| 355 to 375 | 34 to 35 | `md_busy = 1` while the multiplier works |

`x6` and `x7` stay 0, which proves the flushed instructions had no effect.

## Writing a program

Finish with `end: jal x0, end`. Add lines such as `# expect x3 = 13` and `run.py` checks them.

## Known limitations

- ECALL, EBREAK and illegal instructions are detected and carried to WB, but the core does not stop itself. `tb_cpu` ends the simulation instead. The event codes are provisional.
- A misaligned load or store is cancelled and reported as an event.
- FENCE does nothing, because one in-order core with a blocking data cache already keeps memory order.
- The DRAM is a fixed-latency model, not a real DRAM interface.
- Results are simulation cycles. They say nothing about real clock speed.
