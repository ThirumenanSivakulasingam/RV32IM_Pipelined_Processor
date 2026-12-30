# RV32IM Five-Stage Pipelined Processor

**Thirumenan S., University of Peradeniya**

Personal project report. The design started as a group project for CO502 Advanced Computer Architecture.

## 1. Summary

This project is a 32-bit RISC-V processor in Verilog. It implements the RV32I base set and the M extension in a five-stage, single-issue, in-order pipeline. It has separate L1 instruction and data caches, full forwarding, load-use interlocking and branch flushing.

- All 48 target instructions are decoded, and each has at least one decode test.
- 37 of 37 automated checks pass: 29 module testbenches, one memory subsystem testbench, the assembler test and six programs.
- The best measured CPI is 1.70, on a Fibonacci program that starts with empty caches.
- ECALL, EBREAK and illegal instructions are detected, but the core does not yet stop on them by itself (section 10).

All results are from simulation. They give cycle counts, not a clock frequency.

## 2. Instruction set

| Group | Instructions | Count |
|---|---|---:|
| Register ALU | ADD SUB SLL SLT SLTU XOR SRL SRA OR AND | 10 |
| Immediate ALU | ADDI SLTI SLTIU XORI ORI ANDI SLLI SRLI SRAI | 9 |
| Load | LB LH LW LBU LHU | 5 |
| Store | SB SH SW | 3 |
| Branch | BEQ BNE BLT BGE BLTU BGEU | 6 |
| Jump | JAL JALR | 2 |
| Upper immediate | LUI AUIPC | 2 |
| Ordering and system | FENCE ECALL EBREAK | 3 |
| M extension | MUL MULH MULHSU MULHU DIV DIVU REM REMU | 8 |
| **Total** | | **48** |

FENCE.I belongs to the separate Zifencei extension and is not included. Privileged modes, interrupts and compressed instructions are outside Phase 1.

### Encoding formats

| Format | 31:25 | 24:20 | 19:15 | 14:12 | 11:7 | 6:0 |
|---|---|---|---|---|---|---|
| R | funct7 | rs2 | rs1 | funct3 | rd | opcode |
| I | imm[11:5] | imm[4:0] | rs1 | funct3 | rd | opcode |
| S | imm[11:5] | rs2 | rs1 | funct3 | imm[4:0] | opcode |
| B | imm[12\|10:5] | rs2 | rs1 | funct3 | imm[4:1\|11] | opcode |
| U | imm[31:25] | imm[24:20] | imm[19:15] | imm[14:12] | rd | opcode |
| J | imm[20\|10:5] | imm[4:1\|11] | imm[19:15] | imm[14:12] | rd | opcode |

| Class | Opcode | Class | Opcode |
|---|---|---|---|
| Register ALU, M | `0110011` | JAL | `1101111` |
| Immediate ALU | `0010011` | JALR | `1100111` |
| Load | `0000011` | LUI | `0110111` |
| Store | `0100011` | AUIPC | `0010111` |
| Branch | `1100011` | FENCE | `0001111` |
| System | `1110011` | | |

## 3. Architecture

![Five-stage pipeline with all modules](images/architecture.png)

*Figure 1. The implemented pipeline. Teal is fetch and decode, purple is execute and hazard control, blue is registers, memory and write-back. "Pass" is the number of module tests passed.*

| Stage | Work | Modules |
|---|---|---|
| IF | Fetch from the I-cache, update the PC | `program_counter`, `icache` |
| ID | Decode, build the immediate, read registers | `control_unit`, `immediate_gen`, `register_file` |
| EX | Forward operands, compute, resolve branches | `alu`, `multiplier`, `divider`, `branch_unit`, `target_adder` |
| MEM | Load or store through the D-cache | `load_store_unit`, `dcache` |
| WB | Select the result and write the register | `writeback_stage` |

Each pipeline register (`if_id`, `id_ex`, `ex_mem`, `mem_wb`) carries a valid bit. A bubble is an entry with valid = 0. It cannot write a register, access memory, redirect fetch or start the divider. The priority in every pipeline register is reset, then flush, then enable.

Signals have no suffix in IF and ID, and then `_ex`, `_mem` and `_wb`.

## 4. Control signals

| Class | reg_write | alu_src_b | alu_op | res_sel | mem_read | mem_write | wb_sel |
|---|:-:|:-:|---|:-:|:-:|:-:|:-:|
| Register ALU | 1 | 0 | from funct3, funct7 | 00 | 0 | 0 | 00 |
| Immediate ALU | 1 | 1 | from funct3, funct7 | 00 | 0 | 0 | 00 |
| LUI | 1 | 1 | COPY_B | 00 | 0 | 0 | 00 |
| AUIPC | 1 | x | x | 11 | 0 | 0 | 00 |
| Load | 1 | 1 | ADD | 00 | 1 | 0 | 01 |
| Store | 0 | 1 | ADD | 00 | 0 | 1 | x |
| Branch | 0 | x | x | x | 0 | 0 | x |
| JAL, JALR | 1 | x | x | x | 0 | 0 | 10 |
| MUL group | 1 | 0 | x | 01 | 0 | 0 | 00 |
| DIV group | 1 | 0 | x | 10 | 0 | 0 | 00 |
| FENCE, system, illegal | 0 | x | x | x | 0 | 0 | x |

`res_sel`: 00 ALU, 01 multiplier, 10 divider, 11 address adder. `wb_sel`: 00 result, 01 load data, 10 PC + 4.

`alu_op`: ADD 0, SUB 1, AND 2, OR 3, XOR 4, SLL 5, SRL 6, SRA 7, SLT 8, SLTU 9, COPY_B 10.

The control unit sets every output to a safe value before decoding, so an unknown encoding has no side effect.

## 5. Main units

**Register file.** 32 registers of 32 bits, two read ports and one write port. Reads are combinational and writes happen on the rising edge. If WB writes the register that ID is reading, the new value is passed through. x0 always reads 0.

**Multiplier.** One signed 33 x 33-bit multiplication covers all four instructions. The extra bit is the sign for signed operands and 0 for unsigned ones. EX waits 2 cycles.

**Divider.** Restoring division, one quotient bit per cycle. EX waits 33 cycles. Division by zero returns -1 for DIV and the dividend for REM, and the signed overflow case returns the values required by RISC-V.

**Load/store unit.** Selects byte lanes, extends loaded bytes and halfwords, and rejects misaligned accesses before they reach the cache.

**Assembler.** A two-pass Python program. The first pass collects labels, the second encodes. It checks ranges and reports errors with line numbers.

## 6. Memory system

| | Instruction cache | Data cache |
|---|---|---|
| Size | 4 KiB | 4 KiB |
| Organisation | Direct-mapped, 256 lines | 2-way, 128 sets |
| Line | 16 bytes | 16 bytes |
| Address split (tag, index, offset) | 20, 8, 4 bits | 21, 7, 4 bits |
| Replacement | None needed | LRU |
| Write policy | Read-only | Write-back, write-allocate |
| Hit | Same cycle | Same cycle |
| Measured miss, clean line | 6 cycles | 8 cycles |

Both caches handle one miss at a time and use 128-bit line transfers. On a dirty miss, the D-cache first writes the old line back and then refills. Main memory is a model with a configurable fixed latency, not a real DRAM interface.

## 7. Hazards

| Hazard | Solution | Cost |
|---|---|---|
| Result needed by the next instructions | Forward from EX/MEM or WB into EX | 0 cycles |
| Load followed by a user of its result | Hold IF and ID, one bubble in EX | 1 cycle |
| Taken branch or jump | Resolve in EX, flush IF/ID and ID/EX | 2 cycles |
| Multiply or divide | Hold IF, ID and EX | 2 or 33 cycles |
| D-cache miss | Hold every stage | Until the line arrives |
| I-cache miss | Hold the PC, send bubbles | Until the line arrives |

Branches are predicted not taken. If the producers in MEM and WB both match, MEM wins because it is younger. A load in MEM never forwards, because only its address is known there.

When several causes occur together, `hazard_unit` serves the oldest instruction first:

1. D-cache miss: hold everything, including MEM/WB
2. Multiply or divide wait
3. Taken branch or jump
4. Load-use stall
5. I-cache miss

MEM/WB must also be held in case 1. If it moved on, an instruction waiting in EX could lose the value it is forwarding from WB. Adding this fault on purpose confirmed it: three of the four core test programs then failed.

## 8. Verification

| Level | What runs | Result |
|---|---|---|
| Module | 29 self-checking testbenches in `testbench/unit/` | 29 of 29 pass |
| Memory subsystem | Load/store unit, D-cache, controller and RAM together | 1 of 1 passes |
| Assembler | Known machine words, labels, rejected input | 1 of 1 passes |
| System | Six programs on the complete CPU | 6 of 6 pass |
| **Total** | | **37 of 37** |

The testbenches compare against expected values and print PASS or FAIL. The full list with test IDs is in [`evidence/logs/summary.txt`](../evidence/logs/summary.txt).

To check the tests themselves, 83 single faults were planted in a separate reference design, such as a missing x0 check or a wrong byte enable. The module tests detected all 83.

### Example: `programs/hazards/demo.s`

```asm
        addi x1, x0, 5
        addi x2, x1, 3          # x1 forwarded from MEM
        add  x3, x1, x2         # x1 from WB, x2 from MEM
        sw   x3, 0(x0)          # D-cache miss
        lw   x4, 0(x0)
        add  x5, x4, x1         # load-use stall
        beq  x5, x5, skip       # taken, two instructions flushed
        addi x6, x0, 99         # must not execute
        addi x7, x0, 99         # must not execute
skip:   mul  x8, x2, x1
end:    jal  x0, end
```

![Waveform of forwarding, cache miss, load-use stall and flush](images/waveform_hazards.png)

*Figure 2. `demo.s` from 105 ns to about 290 ns.*

| Time | Signal | Meaning |
|---|---|---|
| 115 ns | `fwdA_sel = 01` | x1 is forwarded from MEM |
| 125 ns | `fwdA_sel = 10`, `fwdB_sel = 01` | x1 comes from WB and x2 from MEM |
| 145 to 225 ns | `dcache_miss = 1` | The store waits in MEM for its line |
| 245 ns | `load_use_stall = 1` | ADD waits one cycle for LW |
| 275 ns | `pc_src = 1` | The branch is taken and two instructions are flushed |

![Waveform of the multiply wait and the end of the program](images/waveform_multiply.png)

*Figure 3. The end of `demo.s`. `md_busy` is 1 from 355 to 375 ns while MUL is in EX.*

Final registers: x1 = 5, x2 = 8, x3 = 13, x4 = 13, x5 = 18, x6 = 0, x7 = 0, x8 = 40. The zeros in x6 and x7 show that the flushed instructions had no effect.

## 9. Performance

Every program starts with empty caches.

| Program | Instructions | Cycles | CPI | Load-use stalls | Redirects | D-cache wait | Mul/div wait |
|---|---:|---:|---:|---:|---:|---:|---:|
| `baseline/01_arithmetic` | 13 | 41 | 3.15 | 0 | 1 | 0 | 0 |
| `hazards/01_loop_sum` | 37 | 81 | 2.19 | 0 | 12 | 0 | 0 |
| `hazards/02_muldiv` | 9 | 124 | 13.78 | 0 | 1 | 0 | 103 |
| `hazards/03_bytes` | 10 | 35 | 3.50 | 0 | 1 | 8 | 0 |
| `hazards/04_fibonacci` | 152 | 259 | 1.70 | 12 | 23 | 24 | 0 |
| `hazards/demo` | 9 | 39 | 4.33 | 1 | 2 | 8 | 2 |

Stalls, redirects and waits are taken from `pipeline.txt`. Waits are in cycles. The redirect count includes the final `end: jal x0, end`.

- **Short programs** are dominated by the first instruction fetches, so their CPI is high.
- **Loops** pay 2 cycles for each taken branch. In `04_fibonacci`, 23 redirects cost about 46 cycles, the largest single loss. Branch prediction would help most here.
- **Division** is the slowest operation. Three divisions account for 99 of the 103 waiting cycles in `02_muldiv`.

## 10. Changes from the first design, and limitations

| Original drawing | Implemented | Reason |
|---|---|---|
| Register file writes in the first half-cycle and reads in the second | Same-cycle bypass | Keeps every register on one clock edge |
| Immediate generator receives `instr[31:7]` | Receives the whole instruction | The opcode selects the format |
| Control unit decodes opcode, funct3 and funct7 | Also uses bits 24:20 | Needed to separate ECALL from EBREAK |
| Control unit starts multiply and divide | `pipeline_control` sends one start pulse | A held instruction must not start twice |
| Bubble after MEM on a D-cache miss | MEM/WB is held | Keeps the forwarded value available |
| Pin-level DRAM | Fixed-latency memory model | Enough for functional simulation |

**Limitations**

- ECALL, EBREAK and illegal instructions travel to WB as events, but nothing inside the core stops the pipeline. The testbench ends the simulation. The event codes are provisional, and test SYS-08 has not been run.
- A misaligned access is cancelled and reported as an event. There is no trap handler.
- FENCE needs no action, because a single in-order core with a blocking D-cache keeps memory order.
- The design has not been synthesised, so clock frequency, area and power are unknown.

## 11. Conclusion

The processor runs unscheduled RV32IM programs correctly in simulation, with caches, forwarding, stalls and flushing working together. The next steps are to define and implement the event rules, add branch prediction, and synthesise the design to measure its clock frequency.

## 12. Credits and tools

**Group work:** the project scope, the module list and the original pipeline drawing come from my CO502 project group of three.

**AI assistance:** Claude (Anthropic) was used to write Verilog modules, testbenches, scripts and the first draft of this report.

**Tools:** Icarus Verilog for simulation, GTKWave for waveforms, Python 3 for the assembler and scripts.

## 13. How to reproduce

```
python scripts/run.py programs/hazards/demo.s
python scripts/test_all.py
```

## References

1. RISC-V International, [RV32I Base Integer Instruction Set, Version 2.1](https://docs.riscv.org/reference/isa/unpriv/rv32.html).
2. RISC-V International, [Unprivileged ISA Specification](https://docs.riscv.org/reference/isa/unpriv/unpriv-index.html).
3. CO502 laboratory brief, Phase 1.
4. CO502 project group, [original pipeline drawing](architecture/rv32im_5stage_pipeline_v2.drawio).
