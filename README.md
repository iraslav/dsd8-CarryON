# DSD 8 Processor Technical Report

## 1. Introduction

DSD 8 is an 8 bit Harvard processor implemented in Verilog. The project goal is to implement the frozen processor architecture, integrate its modules, and verify observable instruction behavior against the golden simulator.

The frozen architecture has sixteen opcodes, eight 8 bit general purpose registers, a 9 bit program counter, 512 by 16 instruction memory, 256 by 8 data memory, 256 I/O ports, and the Z, N, C, and V flags. The specification freezes the module interfaces and architectural behavior so independently developed modules can integrate and every implementation can be checked against the same trace contract.

Verification assembles each program, runs it in `tools/dsd8sim.py`, runs the RTL through Icarus Verilog and `tb/tb_dsd8.v`, then compares the retirement trace against the golden trace. A match checks the recorded architectural effects in program order. It does not prove behavior for inputs or states that were not tested.

## 2. Team and task delegation

Ownership below follows the module assignments in the repository README and the course specification. The specification calls for team members to be identified, but personal details were not available in the repository.

| Member | Member Name | Owned RTL modules |
|---|---|---|
| A | Manav Dev | `prog_counter`, `instr_decoder`, `instr_memory` |
| B | Waqar Hussain | `register_file`, `alu`, `flags_reg` |
| C | Junaid Ahmad | `data_memory`, `control_unit`, `io_bus` |

## 3. Project implementation Gantt chart

The chart shows the planned milestones in course weeks 11 through 16. The course specification supplies the milestone deliverables. Calendar dates and actual completion status remain for the team to fill in.

```mermaid
gantt
title Planned milestones by course week
dateFormat X
axisFormat ""
section Planned sequence
M1 end of Week 11 :m1, 0, 1w
M2 end of Week 12 :m2, after m1, 1w
M3 end of Week 13 :m3, after m2, 1w
M4 end of Week 14 :m4, after m3, 1w
M5 end of Week 15 :m5, after m4, 1w
M6 during Week 16 :m6, after m5, 1w
```


## 4. Tools

| Tool | Version or status observed in this session | Use or repository evidence |
|---|---|---|
| Icarus Verilog | 12.0 devel | Compile the RTL and unit benches; `-Wall` top level compile completed without warnings |
| VVP | 12.0 devel | Run the compiled Verilog simulations |
| Python | 3.10.0 | Run the assembler, golden simulator and Python test runners |
| `tools/dsd8asm.py` | Repository script using Python 3.10.0 | Assemble DSD 8 source programs into instruction images |
| `tools/dsd8sim.py` | Repository script using Python 3.10.0 | Execute the behavioral reference and write golden traces |
| `scripts/run_unit_tests.py` | Repository script using Python 3.10.0 | Compile and run the unit benches |
| `scripts/run_conformance.py` | Repository script using Python 3.10.0 | Assemble, simulate and compare each program trace |
| VS Code, EDA Playground | 1.148.0 | Workspace editor |

## 5. System design requirements

The requirement summary follows the project specification. R1 through R25 identify the behavior or verification obligation and the implementation area that addresses it.

| ID | Requirement in brief | Implementing module or evidence |
|---|---|---|
| R1 | Provide eight general purpose 8 bit registers | `register_file` |
| R2 | R0 is an ordinary register, not a constant | `register_file` |
| R3 | Only the eight named arithmetic, logic, shift and compare instructions change flags | `alu`, `flags_reg`, `dsd8_cpu` |
| R4 | Provide 512 read only 16 bit instruction words loaded from an image | `instr_memory` |
| R5 | Provide all 256 byte addresses in data memory | `data_memory` |
| R6 | Reset PC, registers, flags, memory and halt state to the specified values | `prog_counter`, `register_file`, `flags_reg`, `dsd8_cpu`; data memory uses an initial block, discussed in Section 16 |
| R7 | Use synchronous active low reset | Stateful RTL modules with reset inputs; the data memory exception is discussed in Section 16 |
| R8 | HLT stops fetch and retirement and asserts halted | `dsd8_cpu`, `control_unit` |
| R9 | Architectural state remains unchanged after halt | `dsd8_cpu` |
| R10 | The assembler writes reserved instruction fields as zero | `tools/dsd8asm.py` |
| R11 | IN and OUT obey the ready handshake | `dsd8_cpu`, `io_bus` |
| R12 | Preserve required module names, port names and widths | RTL module interfaces |
| R13 | Retire instructions in order, exactly once | `dsd8_cpu` retirement registers |
| R14 | Reset registers, read combinationally, and expose old data on a same cycle read and write | `register_file` |
| R15 | Use a combinational ALU and the specified shared 9 bit adder for ADD, SUB and CMP | `alu` |
| R16 | Clear all data memory bytes by reset | `data_memory`; current reset limitation is described in Section 16 |
| R17 | Compute branch conditions from the flags and assert pc_load only for a taken branch | `control_unit` |
| R18 | Route register read addresses correctly, including the rd field used by ST | `dsd8_cpu` |
| R19 | Hold I/O request, port and write data stable until a ready rising edge; make no architectural update while waiting | `dsd8_cpu` |
| R20 | A peripheral only asserts ready for an active request and accepts back to back requests | `io_bus`, `sim/peripherals.v` |
| R21 | Implement the standard port map, return zero from unmapped reads, discard unmapped writes and avoid an endless wait | `io_bus`, `sim/peripherals.v` |
| R22 | Emit one ordered trace line for each retired instruction, including HLT | `dsd8_cpu`, `tb/tb_dsd8.v` |
| R23 | Zero trace data fields when their write enable is low | `dsd8_cpu` retirement registers |
| R24 | Provide self checking module tests, constrained random ALU testing and a written verification account | `tb/`, `scripts/`, this report |
| R25 | Report coverage for the five required corner operands in both ALU inputs | `tb/tb_alu_random.v` |

The instruction word uses five formats. The diagram shows field widths and bit positions. The carry convention is C = 1 when an addition carries out; for subtraction and compare it means no borrow, so an unsigned comparison has C = 1 when the left operand is at least the right operand.

![DSD 8 instruction formats](Images/dsd8_instruction_formats.svg)

| Flag | Meaning |
|---|---|
| Z | The 8 bit result is zero |
| N | Bit 7 of the result is one |
| C | Addition carry out; for SUB and CMP, one means no borrow |
| V | Signed overflow |

ADD, SUB, AND, OR, XOR, SHL, SHR and CMP update the flags. Other instructions leave them unchanged.

| Port | Name | Access and function |
|---|---|---|
| 0x00 | SWITCHES | Read eight slide switches |
| 0x01 | BUTTONS | Read five debounced buttons |
| 0x02 | LEDS | Write and latch eight LED values |
| 0x10 | SEG_VALUE | Write the value displayed in hexadecimal |
| 0x11 | SEG_ENABLE | Write the digit enable mask |
| 0x20 | UART_TX | Write a transmit byte |
| 0x21 | UART_RX | Read a received byte |
| 0x22 | UART_STATUS | Read transmit busy and receive valid bits |
| 0x30 | TIMER_COUNT | Read the timer counter |
| 0x31 | TIMER_CTRL | Write timer enable and clear bits |
| 0x40 | SLOW_ECHO | Read or write the delayed test peripheral |

The I/O handshake is request and acknowledge. The CPU holds `io_rd` or `io_wr`, `io_port`, and `io_wdata` until a rising edge observes `io_ready`. The CPU does not update architectural state while the peripheral is not ready.

## 6. System architecture

![DSD 8 system architecture](Images/dsd8_architecture.svg)

The instance tree is:

```text
dsd8_top
  cpu: dsd8_cpu
    decoder: instr_decoder
    control: control_unit
    pc_unit: prog_counter
    registers: register_file
    integer_alu: alu
    flags_unit: flags_reg
    memory: data_memory
  imem: instr_memory
  bus: io_bus
  fpu: fpu_top
    add_unit: fpu_add
    mul_unit: fpu_mul
```

In the conformance harness, `tb_dsd8` also instantiates `dsd8_ref_peripherals`. The top level fetches an instruction through the 9 bit PC and 512 word instruction memory. The decoder provides fields to the combinational control unit and the datapath.

The register file supplies two operands. The ALU produces the arithmetic or logic result and candidate flags. The writeback mux selects ALU data, data memory data, an immediate or I/O input data. State updates occur on clock edges, and the CPU captures one retirement record for each completed instruction.

The control unit is combinational in this implementation. The CPU has `io_pending_r` to hold I/O requests until ready, `halt_pending_r` to emit the HLT trace before `halted` rises, and `retire_r` for the retirement pulse. Its own `pc_en` is used by the CPU, while the control unit `pc_en` and `retire` outputs are intentionally left unconnected.

| Module | RTL port list | Responsibility |
|---|---|---|
| `dsd8_top` | `clk`, `rst_n`, `switches[7:0]`, `buttons[4:0]` to `leds[7:0]`, `seg[6:0]`, `an[3:0]`, `halted`; parameter `IMAGE` | Connects the CPU, instruction memory, I/O bus and FPU. It exposes the board inputs and outputs. |
| `dsd8_cpu` | `clk`, `rst_n`, `imem_addr[8:0]`, `imem_data[15:0]`, `io_port[7:0]`, `io_wdata[7:0]`, `io_rdata[7:0]`, `io_rd`, `io_wr`, `io_ready`, `halted`, `retire`, `retire_pc[8:0]`, `retire_ir[15:0]`, `retire_rf_we`, `retire_rf_addr[2:0]`, `retire_rf_data[7:0]`, `retire_mem_we`, `retire_mem_addr[7:0]`, `retire_mem_data[7:0]`, `retire_flags[3:0]` | Connects the instruction path, datapath and control. It owns I/O wait, halt and trace timing. |
| `prog_counter` | `clk`, `rst_n`, `pc_en`, `pc_load`, `branch_addr[8:0]` to `pc[8:0]` | Holds the current instruction address. It increments or loads a branch target when enabled. |
| `instr_memory` | `clk`, `addr[8:0]` to `data[15:0]`; parameter `IMAGE` | Loads a read only instruction image with `$readmemh`. It supplies the word at the current address. |
| `instr_decoder` | `instr[15:0]` to `opcode[3:0]`, `rd[2:0]`, `rs1[2:0]`, `rs2[2:0]`, `imm8[7:0]`, `addr9[8:0]`, `cond[2:0]`, `port[7:0]`, `io_dir` | Splits the instruction word into fields. Its outputs are combinational. |
| `register_file` | `clk`, `rst_n`, `ra1[2:0]`, `ra2[2:0]`, `we`, `wa[2:0]`, `wd[7:0]` to `rd1[7:0]`, `rd2[7:0]` | Holds the eight architectural registers. The two read ports are combinational and a same cycle read returns the old value. |
| `alu` | `a[7:0]`, `b[7:0]`, `op[3:0]` to `result[7:0]`, `flag_z`, `flag_n`, `flag_c`, `flag_v` | Performs arithmetic, logic and shifts. ADD, SUB and CMP share the 9 bit adder. |
| `flags_reg` | `clk`, `rst_n`, `flags_we`, `flags_in[3:0]` to `flags_out[3:0]` | Stores the architectural Z, N, C and V flags. It updates only when enabled. |
| `data_memory` | `clk`, `addr[7:0]`, `we`, `wdata[7:0]` to `rdata[7:0]` | Provides 256 byte locations with combinational reads and clocked writes. It has no reset port. |
| `control_unit` | `clk`, `rst_n`, `opcode[3:0]`, `cond[2:0]`, `flags[3:0]`, `io_ready` to `pc_en`, `pc_load`, `rf_we`, `mem_we`, `io_rd`, `io_wr`, `flags_we`, `wb_sel[1:0]`, `halted`, `retire` | Decodes the instruction and branch condition into control outputs. The implementation is combinational. |
| `io_bus` | `clk`, `rst_n`, `io_port[7:0]`, `io_wdata[7:0]`, `io_rd`, `io_wr`, `switches[7:0]`, `buttons[4:0]`, `periph_rdata[7:0]`, `periph_ready`, `fpu_rdata[7:0]` to `io_rdata[7:0]`, `io_ready`, `leds[7:0]`, `seg_value[7:0]`, `seg_enable[7:0]`, `periph_port[7:0]`, `periph_wdata[7:0]`, `periph_rd`, `periph_wr`, `fpu_rd`, `fpu_wr` | Decodes local ports and forwards peripheral requests. It returns zero for unmapped reads and accepts unmapped writes. |
| `fpu_top` | `clk`, `rst_n`, `port[7:0]`, `wdata[7:0]`, `rd`, `wr` to `rdata[7:0]`, `ready`, `operand_a[15:0]`, `operand_b[15:0]`, `result[15:0]`, `busy`, `done`, `invalid`, `overflow`, `underflow`, `inexact` | Implements the memory mapped FPU register interface. It selects and commits the add or multiply result. |
| `fpu_add` | `a[15:0]`, `b[15:0]`, `sub` to `result[15:0]`, `invalid`, `overflow`, `underflow`, `inexact` | Calculates binary16 addition or subtraction combinationally. It reports result status flags. |
| `fpu_mul` | `a[15:0]`, `b[15:0]` to `result[15:0]`, `invalid`, `overflow`, `underflow`, `inexact` | Calculates binary16 multiplication combinationally. It reports result status flags. |
| `dsd8_ref_peripherals` | `clk`, `rst_n`, `periph_port[7:0]`, `periph_wdata[7:0]`, `periph_rd`, `periph_wr` to `periph_rdata[7:0]`, `periph_ready` | Models the UART, timer and SLOW_ECHO ports for simulation. It is instantiated by the test harness, not by `dsd8_top`. |

`dsd8_top` ties the peripheral input data to zero and ready high and leaves the peripheral request outputs open. The conformance harness instead connects the simulation peripheral model. Therefore the harness is the evidence for UART, timer and SLOW_ECHO behavior, not a standalone simulation of `dsd8_top`.

## 7. Instruction execution and timing diagrams

### Instruction flow

![Instruction execution and retirement flow](Images/dsd8_instruction_flow.svg)

### Waveforms from RTL simulation

Each image below was generated from signal transitions in an Icarus VCD captured by the existing `tb_dsd8.v` harness. The directed assembly programs were created in a scratch directory and were not added to the repository. The waveform rows show fetch PC and instruction, control signals, register write data, flags, I/O request and ready, retirement and halted.

#### ADD with flag update

![ADD flags VCD waveform](doc/img/wf_add_flags.svg)

| Cycle | Observed event |
|---|---|
| 1 | LDI retires and writes R1 = 7F |
| 2 | LDI retires and writes R2 = 01 |
| 3 | ADD retires and writes R3 = 80; flags are 0101 |
| 4 | HLT retires; halted asserts on the following cycle |
| 5 | No instruction retires after halt |

#### Store then load the same address

![Store and load VCD waveform](doc/img/wf_store_load.svg)

| Cycle | Observed event |
|---|---|
| 1 | LDI writes R1 = 20 |
| 2 | LDI writes R2 = A5 |
| 3 | ST writes A5 to data address 20 |
| 4 | LD reads address 20 and writes R3 = A5 |
| 5 | HLT retires |
| 6 | Halted is asserted and no new instruction retires |

#### Taken BEQ

![Taken BEQ VCD waveform](doc/img/wf_beq_taken.svg)

| Cycle | Observed event |
|---|---|
| 1 | LDI writes R1 = 00 |
| 2 | LDI writes R2 = 00 |
| 3 | CMP retires with flags 1010 |
| 4 | BEQ retires and selects the target, skipping the fall through LDI |
| 5 | HLT at the target retires |
| 6 | Halted is asserted |

#### Not taken BEQ

![Not taken BEQ VCD waveform](doc/img/wf_beq_not_taken.svg)

| Cycle | Observed event |
|---|---|
| 1 | LDI writes R1 = 00 |
| 2 | LDI writes R2 = 01 |
| 3 | CMP retires with flags 0100 |
| 4 | BEQ retires without loading the target |
| 5 | The fall through LDI writes R3 = 55 |
| 6 | HLT retires |
| 7 | Halted is asserted |

#### CMP followed by BCS

![CMP and BCS VCD waveform](doc/img/wf_cmp_bcs.svg)

| Cycle | Observed event |
|---|---|
| 1 | LDI writes R1 = 02 |
| 2 | LDI writes R2 = 01 |
| 3 | CMP retires with flags 0010, including C = 1 for no borrow |
| 4 | BCS retires and selects the target |
| 5 | HLT at the target retires |
| 6 | Halted is asserted |

#### IN from SWITCHES

![SWITCHES input VCD waveform](doc/img/wf_switches.svg)

| Cycle | Observed event |
|---|---|
| 1 | IN request to port 00 is active; ready is 1 and PC holds for the request edge |
| 2 | IN retires and writes the harness switch value 00 to R1 |
| 3 | HLT retires |
| 4 | Halted is asserted |

#### OUT to LEDS

![LEDS output VCD waveform](doc/img/wf_leds.svg)

| Cycle | Observed event |
|---|---|
| 1 | LDI writes R1 = 5B |
| 2 | OUT request to port 02 is active; ready is 1 |
| 3 | OUT retires and the LED register receives 5B |
| 4 | HLT retires |
| 5 | Halted is asserted |

#### IN from SLOW_ECHO

![SLOW_ECHO input VCD waveform](doc/img/wf_slow_echo.svg)

| Cycle | Observed event |
|---|---|
| 1 | IN request to port 40 is active; ready is 0 and PC holds |
| 2 | The request remains active; ready is still 0 |
| 3 | The request remains active; ready becomes 1 |
| 4 | IN retires and writes the returned value to R1 |
| 5 | HLT retires |
| 6 | Halted is asserted |

#### HLT

![HLT VCD waveform](doc/img/wf_hlt.svg)

| Cycle | Observed event |
|---|---|
| 1 | HLT retires and produces its trace line |
| 2 | Halted asserts; no further instruction retires |

### Retirement trace format

The trace has ten fields: sequence number, retired PC, instruction word, register write enable, register address, register data, memory write enable, memory address, memory data, and Z N C V flags after the instruction. Fields for disabled writes are zero. The following lines are from this session's RTL trace output:

```text
0003 002 4408 1 2 00 0 00 00 1010
0003 002 3200 0 0 00 1 2a d6 0000
```

The first line records an ADD instruction, a write to R2, and the resulting flags. The second records a data memory write at address 2A with value D6 and no register write.

## 8. Additional part: the FPU

The FPU is a team add on outside the frozen processor instruction set. Programs access it only through I/O ports. It represents IEEE 754 binary16 values with one sign bit, five exponent bits, ten fraction bits and exponent bias 15. Normal values have a hidden leading one. Subnormal values have no hidden one and use an effective exponent of minus fourteen. An all ones exponent with a zero fraction is infinity; a nonzero fraction is NaN. Finite results use round to nearest, ties to even. The open findings below limit its IEEE 754 behavior. See [FPU_NOTES.md](doc/FPU_NOTES.md) for the detailed review.

| Port | Access | Use |
|---|---|---|
| 0x50 | Read and write | Operand A low byte |
| 0x51 | Read and write | Operand A high byte |
| 0x52 | Read and write | Operand B low byte |
| 0x53 | Read and write | Operand B high byte |
| 0x54 | Write | Start in bit 0; operation in bits 2:1 |
| 0x55 | Read | Busy bit 0, done bit 1, invalid bit 2, overflow bit 3, underflow bit 4, inexact bit 5 |
| 0x56 | Read | Result low byte |
| 0x57 | Read | Result high byte |

The start write is accepted while idle. The result is committed after three clock cycles, busy clears and done sets. The CPU I/O instruction itself takes two cycles at minimum because the CPU first records the request and then completes it on a ready edge. A slow peripheral adds wait cycles. These timings are visible to programs.

Writes while busy are ignored. An accepted start clears done and the exception flags. A result read before done returns the previous result. The `ready` output of `fpu_top` is always high, and the top level leaves it unconnected.

The repository program uses this polling loop:

```asm
WAIT: IN R3, 0x55
LDI R4, 0x02
AND R5, R3, R4
BEQ WAIT
```

The loop reads status port 0x55, masks done bit 1, and repeats while the result is not done. `io_bus` decodes ports 0x50 through 0x57 to `fpu_top`. `fpu_top` drives both arithmetic units combinationally and selects the add or multiply result when committing it.

```mermaid
flowchart TD
    Cpu["DSD 8 CPU"]
    Bus["io_bus port decode"]
    Top["fpu_top registers and timing"]
    Add["fpu_add add or subtract"]
    Mul["fpu_mul multiply"]
    Result["result and status"]
    Cpu -->|"I/O request"| Bus
    Bus -->|"ports 0x50 to 0x57"| Top
    Top -->|"operation 00 or 01"| Add
    Top -->|"operation 10"| Mul
    Add -->|"combinational result and flags"| Top
    Mul -->|"combinational result and flags"| Top
    Top -->|"read result or status"| Result
    Result -->|"I/O read data"| Bus
    Bus -->|"I/O response"| Cpu
```

Open FPU findings are the negative zero sign loss in add or subtract and the invalid status flag being set for quiet NaN inputs. NaN results use a canonical encoding rather than retaining an input payload. These are documented as open findings, not fixed.

## 9. Process of development

The repository assigns modules to members and records integration issues, but it does not contain dated implementation records for every module. The recorded CPU integration connected the decoder, PC, register file, flags, ALU, data memory and control unit, then compared instruction traces against the golden simulator. Exact pass counts at each integration stage were not preserved.

The first attempted clocked control FSM asserted halted before the HLT trace line, so the trace comparison stopped without the final HLT record. That attempt also changed when `local05_fpu` sampled status. The second clocked FSM passed the conformance run recorded in `BUGS.md`, but the frozen control unit bench expected combinational outputs. The final design keeps `control_unit` combinational and places I/O wait, HLT and retirement timing in `dsd8_cpu`.

## 10. Reported bugs and how they were resolved

The table summarizes the entries in [BUGS.md](BUGS.md). Historical findings are shown as recorded; the two FPU findings remain open.

| ID | Finding | Recorded outcome |
|---|---|---|
| BUG01 | ADD, SUB and CMP initially used separate arithmetic operators | Fixed by sharing the 9 bit adder |
| BUG02 | ALU temporary value was not assigned on every path | Fixed by removing the variable and assigning combinational defaults |
| BUG03 | CPU initially duplicated module state and logic | Fixed by instantiating the separately tested modules |
| BUG04 | First FSM attempt asserted halted before the HLT trace line | Fixed by keeping halt and retirement timing in the CPU |
| BUG05 | First FSM attempt changed FPU status sampling time | Fixed by restoring the original instruction timing |
| BUG06 | Second clocked FSM conflicted with the frozen combinational control unit bench | Fixed by keeping the control unit combinational |
| BUG07 | Control unit had no direction input for IN versus OUT | Fixed by mapping the instruction direction bit through `cu_cond` |
| BUG08 | README described T09 incorrectly | Fixed by distinguishing the overflow test from the local memory test |
| BUG09 | Control integration changed HLT and FPU timing | Fixed by keeping pending and retirement timing in the CPU |
| BUG10 | Add or subtract can return positive zero for a negative zero result | Open, not fixed |
| BUG11 | Quiet NaN operands set the invalid status flag | Open, not fixed |

The bug log records five findings under review, three under conformance diff, two under unit test and two under inspection. BUG09 appears in both the conformance diff and unit test categories, so the category total counts finding methods, not unique rows.

### Three instructive examples

**Shared adder.** The initial ALU had separate addition and subtraction operators for ADD, SUB and CMP. This conflicted with R15. The final ALU selects `b` or its complement and uses one 9 bit sum; for SUB and CMP it adds one, making C = 1 mean no borrow.

**First FSM attempt.** The recorded failure was a trace timing error, not an arithmetic result error. The current HLT waveform gives the observable sequence:

| Cycle | Current design event |
|---|---|
| 1 | HLT retires and the trace line is written |
| 2 | `halted` asserts and retirement stops |

The earlier attempt asserted `halted` before the HLT trace line. The old FSM source and its cycle waveform were not retained, so its exact cycle count cannot be reconstructed. The FPU timing visible to `local05_fpu` is:

| Edge relative to accepted start | Busy | FPU action |
|---|---|---|
| Start edge | 1 | Store operation and set countdown to 2 |
| First following edge | 1 | Decrement countdown |
| Second following edge | 1 | Decrement countdown to zero |
| Third following edge | 0 | Commit result, clear busy and set done |

**Second FSM attempt.** `BUG06` records that the clocked control unit did not match the frozen `tb_control_unit.v` contract, which checks combinational outputs. The final design satisfies that contract by leaving the control unit combinational and keeping stateful sequencing in the CPU.

The repository has no Git history. TODO(team): add commit links if the history becomes available.

## 11. Test bench design strategy

The verification uses three layers. The self checking Verilog benches test modules and integrated wrappers. The constrained random ALU bench compares the RTL against an independent behavioral reference and reports coverage. The conformance runner executes programs in the Python golden simulator and in RTL, then compares their retirement traces.

| Unit bench | What it checks |
|---|---|
| `tb_alu_example.v` | Directed results and flags for the ALU operation set |
| `tb_alu_random.v` | Constrained random ALU results, flags and corner operand coverage |
| `tb_control_unit.v` | Combinational instruction controls, branch decisions and I/O control |
| `tb_cpu.v` | CPU execution of the assembled top demo and retirement behavior |
| `tb_data_memory.v` | Data memory initialization, reads and writes |
| `tb_dsd8_top.v` | Top level instruction execution and visible output |
| `tb_flags_reg.v` | Flag reset, enabled update and hold behavior |
| `tb_fpu.v` | FPU ports, arithmetic results, status, special values and operation timing |
| `tb_instr_decoder.v` | Instruction field decoding |
| `tb_instr_memory.v` | Instruction image loading and addressed reads |
| `tb_io_bus.v` | Port decode, I/O data, request routing and ready behavior |
| `tb_module_smoke.v` | Basic module connectivity and integrated datapath operation |
| `tb_prog_counter.v` | Reset, increment, branch load and hold behavior |
| `tb_register_file.v` | Register reset, reads, writes and same cycle read behavior |

The random test used seed 20261029 and ran 12,000 operand pairs for each of the eight ALU operations, for 96,000 random pairs total. It reported zero mismatches. It also checked 206 directed vectors for defined operations and 16 vectors for out of range operation codes.

The required corner operands are 00, 01, 7F, 80 and FF. The bench reports the number of appearances in each input and the number of the 25 possible corner pairs hit. These are coverage observations, not assertions that all possible byte pairs were checked.

| Operation | 00 A/B | 01 A/B | 7F A/B | 80 A/B | FF A/B | Corner pairs hit |
|---|---:|---:|---:|---:|---:|---:|
| ADD | 925 / 887 | 980 / 944 | 894 / 927 | 962 / 893 | 912 / 901 | 25 / 25 |
| SUB | 948 / 963 | 951 / 934 | 948 / 916 | 956 / 939 | 894 / 922 | 25 / 25 |
| AND | 922 / 948 | 934 / 924 | 931 / 924 | 929 / 937 | 886 / 936 | 25 / 25 |
| OR | 892 / 888 | 903 / 920 | 937 / 879 | 907 / 898 | 895 / 940 | 25 / 25 |
| XOR | 953 / 1012 | 893 / 914 | 881 / 894 | 941 / 918 | 948 / 951 | 25 / 25 |
| SHL | 951 / 925 | 941 / 967 | 944 / 908 | 932 / 910 | 931 / 991 | 25 / 25 |
| SHR | 857 / 945 | 901 / 919 | 978 / 928 | 916 / 935 | 908 / 898 | 25 / 25 |
| CMP | 941 / 918 | 954 / 941 | 916 / 914 | 917 / 934 | 905 / 906 | 25 / 25 |

This demonstrates the R25 coverage evidence for both operand positions. It does not prove all possible input pairs, the whole processor datapath, timing with external hardware, or synthesized timing.

## 12. Performance on our testbenches

The unit runner executed each bench and reported a pass. The random ALU result and coverage evidence are in Section 11.

| Unit bench | Result |
|---|---|
| `tb_alu_example.v` | PASS |
| `tb_alu_random.v` | PASS, 96,000 random pairs and zero mismatches |
| `tb_control_unit.v` | PASS |
| `tb_cpu.v` | PASS |
| `tb_data_memory.v` | PASS |
| `tb_dsd8_top.v` | PASS |
| `tb_flags_reg.v` | PASS |
| `tb_fpu.v` | PASS |
| `tb_instr_decoder.v` | PASS |
| `tb_instr_memory.v` | PASS |
| `tb_io_bus.v` | PASS |
| `tb_module_smoke.v` | PASS |
| `tb_prog_counter.v` | PASS |
| `tb_register_file.v` | PASS |
| **Total** | **14 / 14 passed** |

## 13. Performance on supplied and other testbenches

The table lists every program found under `tests/conformance`. Instructions and cycles came from the RTL trace and the VCD measured in this session. Line counts came from each assembly file.

The repository describes T01 through T40 as team authored. The course specification describes T31 through T35 as I/O tests and T36 through T40 as integration programs, but the checked in files with those names are FPU programs. The checked in T05 is an addition carry test while the specification lists T05 as NOP; the checked in T09 is a signed overflow test while the specification lists T09 as a data memory initialization test. No original program set or Git history was present for direct comparison. The samples are worked examples from the specification, not the numbered conformance set.

| Program | Lines | Purpose and source | Result | Retired | Cycles |
|---|---:|---|---|---:|---:|
| `local01_boundaries` | 10 | Local register and immediate boundaries | PASS | 9 | 9 |
| `local02_memory` | 8 | Local memory store, load and initialization | PASS | 7 | 7 |
| `local03_flags` | 15 | Local flags, carry, overflow and branch checks | PASS | 7 | 7 |
| `local04_io` | 6 | Local switches, LEDs and unmapped I/O | PASS | 5 | 9 |
| `local05_fpu` | 18 | Local binary16 add and result read | PASS | 21 | 30 |
| `local06_top_demo` | 3 | Local LED output demo | PASS | 3 | 4 |
| `sample01_multiply` | 20 | Specification worked example, repeated addition | PASS | 51 | 52 |
| `sample02_popcount` | 19 | Specification worked example, population count | PASS | 44 | 45 |
| `T01_reset_and_zero_register` | 5 | Team program, register setup after reset | PASS | 4 | 4 |
| `T02_immediate_bit_patterns` | 6 | Team program, boundary immediate values | PASS | 5 | 5 |
| `T03_register_copy_network` | 7 | Team program, register copies | PASS | 6 | 6 |
| `T04_nop_interleaving` | 7 | Team program, NOP behavior | PASS | 6 | 6 |
| `T05_addition_carry` | 5 | Team program, addition carry | PASS | 4 | 4 |
| `T06_subtraction_without_borrow` | 5 | Team program, subtraction without borrow | PASS | 4 | 4 |
| `T07_subtraction_with_borrow` | 5 | Team program, subtraction with borrow | PASS | 4 | 4 |
| `T08_signed_overflow_positive` | 5 | Team program, positive signed overflow | PASS | 4 | 4 |
| `T09_signed_overflow_negative` | 5 | Team program, negative signed overflow | PASS | 4 | 4 |
| `T10_logic_truth_table` | 7 | Team program, logic operations | PASS | 6 | 6 |
| `T11_shift_left_edges` | 6 | Team program, left shift and carry | PASS | 5 | 5 |
| `T12_shift_right_edges` | 5 | Team program, logical right shift | PASS | 4 | 4 |
| `T13_zero_flag_from_logic` | 7 | Team program, zero flag from XOR | PASS | 5 | 5 |
| `T14_negative_flag_from_sub` | 7 | Team program, negative flag and branch | PASS | 5 | 5 |
| `T15_memory_round_trip` | 6 | Team program, store then load | PASS | 5 | 5 |
| `T16_memory_address_zero` | 6 | Team program, data address zero | PASS | 5 | 5 |
| `T17_memory_address_top` | 6 | Team program, data address FF | PASS | 5 | 5 |
| `T18_memory_isolation` | 12 | Team program, independent memory addresses | PASS | 11 | 11 |
| `T19_load_store_source_overlap` | 5 | Team program, source and address overlap | PASS | 4 | 4 |
| `T20_compare_without_writeback` | 5 | Team program, compare without register write | PASS | 4 | 4 |
| `T21_branch_equal` | 6 | Team program, equal branch | PASS | 4 | 4 |
| `T22_branch_not_equal` | 7 | Team program, not equal branch | PASS | 5 | 5 |
| `T23_branch_carry` | 7 | Team program, carry branch | PASS | 5 | 5 |
| `T24_branch_no_carry` | 7 | Team program, no carry branch | PASS | 5 | 5 |
| `T25_branch_negative` | 7 | Team program, negative branch | PASS | 5 | 5 |
| `T26_branch_positive` | 7 | Team program, positive branch | PASS | 5 | 5 |
| `T27_branch_overflow` | 7 | Team program, overflow branch | PASS | 5 | 5 |
| `T28_branch_no_overflow` | 7 | Team program, no overflow branch | PASS | 5 | 5 |
| `T29_countdown_loop` | 6 | Team program, finite countdown loop | PASS | 13 | 13 |
| `T30_unconditional_jump` | 6 | Team program, unconditional jump | PASS | 3 | 3 |
| `T31_fpu_add_binary16` | 18 | Team FPU program, binary16 add | PASS | 21 | 30 |
| `T32_fpu_sub_binary16` | 18 | Team FPU program, binary16 subtract | PASS | 21 | 30 |
| `T33_fpu_mul_binary16` | 18 | Team FPU program, binary16 multiply | PASS | 21 | 30 |
| `T34_fpu_negative_add` | 18 | Team FPU program, negative add | PASS | 21 | 30 |
| `T35_fpu_zero_multiply` | 18 | Team FPU program, zero multiply | PASS | 21 | 30 |
| `T36_fpu_infinity_input` | 18 | Team FPU program, infinity input | PASS | 21 | 30 |
| `T37_fpu_fractional_add` | 18 | Team FPU program, fractional add | PASS | 21 | 30 |
| `T38_fpu_fractional_multiply` | 18 | Team FPU program, fractional multiply | PASS | 21 | 30 |
| `T39_fpu_fractional_subtract` | 18 | Team FPU program, fractional subtract | PASS | 21 | 30 |
| `T40_fpu_result_and_status_reads` | 18 | Team FPU program, result and status reads | PASS | 21 | 30 |

The course supplied harness and reference peripheral model are in `tb/tb_dsd8.v` and `sim/peripherals.v`. The Python assembler and golden simulator are in `tools/`. The T01 through T40 assembly files are identified as authored for this project by `tests/conformance/README.md`; the original instructor T31 through T40 files were not present, so those original tests were not run.

## 14. Performance analysis

Cycles per instruction is measured as active rising clock edges from reset release through the HLT retirement edge, divided by retired instructions. The table repeats the measured program totals to make the CPI calculation explicit. The weighted average is total measured cycles divided by total retired instructions. The arithmetic mean is the mean of the per program CPI values.

| Program | Retired | Cycles | CPI |
|---|---:|---:|---:|
| `local01_boundaries` | 9 | 9 | 1.000 |
| `local02_memory` | 7 | 7 | 1.000 |
| `local03_flags` | 7 | 7 | 1.000 |
| `local04_io` | 5 | 9 | 1.800 |
| `local05_fpu` | 21 | 30 | 1.429 |
| `local06_top_demo` | 3 | 4 | 1.333 |
| `sample01_multiply` | 51 | 52 | 1.020 |
| `sample02_popcount` | 44 | 45 | 1.023 |
| `T01_reset_and_zero_register` | 4 | 4 | 1.000 |
| `T02_immediate_bit_patterns` | 5 | 5 | 1.000 |
| `T03_register_copy_network` | 6 | 6 | 1.000 |
| `T04_nop_interleaving` | 6 | 6 | 1.000 |
| `T05_addition_carry` | 4 | 4 | 1.000 |
| `T06_subtraction_without_borrow` | 4 | 4 | 1.000 |
| `T07_subtraction_with_borrow` | 4 | 4 | 1.000 |
| `T08_signed_overflow_positive` | 4 | 4 | 1.000 |
| `T09_signed_overflow_negative` | 4 | 4 | 1.000 |
| `T10_logic_truth_table` | 6 | 6 | 1.000 |
| `T11_shift_left_edges` | 5 | 5 | 1.000 |
| `T12_shift_right_edges` | 4 | 4 | 1.000 |
| `T13_zero_flag_from_logic` | 5 | 5 | 1.000 |
| `T14_negative_flag_from_sub` | 5 | 5 | 1.000 |
| `T15_memory_round_trip` | 5 | 5 | 1.000 |
| `T16_memory_address_zero` | 5 | 5 | 1.000 |
| `T17_memory_address_top` | 5 | 5 | 1.000 |
| `T18_memory_isolation` | 11 | 11 | 1.000 |
| `T19_load_store_source_overlap` | 4 | 4 | 1.000 |
| `T20_compare_without_writeback` | 4 | 4 | 1.000 |
| `T21_branch_equal` | 4 | 4 | 1.000 |
| `T22_branch_not_equal` | 5 | 5 | 1.000 |
| `T23_branch_carry` | 5 | 5 | 1.000 |
| `T24_branch_no_carry` | 5 | 5 | 1.000 |
| `T25_branch_negative` | 5 | 5 | 1.000 |
| `T26_branch_positive` | 5 | 5 | 1.000 |
| `T27_branch_overflow` | 5 | 5 | 1.000 |
| `T28_branch_no_overflow` | 5 | 5 | 1.000 |
| `T29_countdown_loop` | 13 | 13 | 1.000 |
| `T30_unconditional_jump` | 3 | 3 | 1.000 |
| `T31_fpu_add_binary16` | 21 | 30 | 1.429 |
| `T32_fpu_sub_binary16` | 21 | 30 | 1.429 |
| `T33_fpu_mul_binary16` | 21 | 30 | 1.429 |
| `T34_fpu_negative_add` | 21 | 30 | 1.429 |
| `T35_fpu_zero_multiply` | 21 | 30 | 1.429 |
| `T36_fpu_infinity_input` | 21 | 30 | 1.429 |
| `T37_fpu_fractional_add` | 21 | 30 | 1.429 |
| `T38_fpu_fractional_multiply` | 21 | 30 | 1.429 |
| `T39_fpu_fractional_subtract` | 21 | 30 | 1.429 |
| `T40_fpu_result_and_status_reads` | 21 | 30 | 1.429 |

The measured total is 618 cycles for 512 retired instructions. Weighted CPI is 1.207 and arithmetic mean CPI is 1.123. Minimum CPI is 1.000. Maximum CPI is 1.800 for `local04_io`.

The type totals below use retirement intervals from the VCDs. I/O instructions average two cycles because the CPU first records the request, then completes it on a ready edge. The SLOW_ECHO directed waveform adds further wait cycles. HLT itself is one cycle in this measurement; the following halted assertion is outside the interval ending at HLT retirement.

| Instruction type | Retired | Measured cycles | CPI |
|---|---:|---:|---:|
| NOP | 3 | 3 | 1.000 |
| LDI | 164 | 164 | 1.000 |
| LD | 8 | 8 | 1.000 |
| ST | 7 | 7 | 1.000 |
| ADD | 20 | 20 | 1.000 |
| SUB | 27 | 27 | 1.000 |
| AND | 23 | 23 | 1.000 |
| OR | 8 | 8 | 1.000 |
| XOR | 3 | 3 | 1.000 |
| SHL | 2 | 2 | 1.000 |
| SHR | 10 | 10 | 1.000 |
| CMP | 12 | 12 | 1.000 |
| JMP | 8 | 8 | 1.000 |
| Conditional branch | 63 | 63 | 1.000 |
| IN and OUT | 106 | 212 | 2.000 |
| HLT | 48 | 48 | 1.000 |

The longest evident combinational path from the RTL is instruction fetch and decode, register address selection, combinational register read, ALU operation, writeback selection and the destination register input. This is a structural reading of the RTL, not a gate depth or timing measurement. No synthesis timing tool was available, so no clock frequency or critical path delay is claimed.

The ISA has no ADD immediate instruction and no distinct register move opcode; the assembler implements MOV as OR of a register with itself. Some programs reserve a register for the value one, as the specification's sort example does, but R1 says R7 and every other register remain general purpose. The shared adder serves arithmetic and compare. I/O waits hold architectural state. Data memory uses a combinational read and clocked write model.

Possible improvements are proposals only. Pipelining could improve instruction throughput but would add hazards and retirement ordering work. An ADD immediate or move instruction could reduce instruction count but would change the frozen ISA. A signed compare branch could simplify some programs but would also change the ISA. A data memory reset mechanism could meet R16 after reset, but the current frozen memory port list would need review.

## 15. Challenges, lessons learned and key takeaways

The integration record shows that timing was part of the processor interface. The first clocked FSM changed when HLT retired and when `local05_fpu` observed status. The final CPU keeps those timing decisions in its pending and retirement registers.

The frozen control unit bench expected combinational outputs. A clocked control unit could not satisfy that contract even when the program traces matched. Keeping the controller combinational and sequencing waits in the CPU met both contracts.

The data memory has no reset input. Initializing it works for the simulation start state, but it does not clear memory on a later reset. This remains open against R16.

The trace comparison provides a useful integration boundary. A byte difference identifies the first retired instruction where observable state diverges; a matching trace is a useful regression signal, but not proof for untested inputs. The bug log shows the shared adder issue was recorded during review, while control timing problems were exposed at integration.


## 16. Known limitations and open items

| Item | Current state |
|---|---|
| Data memory reset | `data_memory` has no reset input. Its `initial` block fills memory with zero at simulation startup, but reset does not clear values after they have changed. This does not fully implement R16 for a later reset. |
| Control unit outputs | The CPU leaves the control unit `pc_en` and `retire` outputs unconnected and computes its own sequencing and retirement. This is intentional in the current integration. |
| FPU negative zero | `fpu_add` can return positive zero when the mathematically correct result is negative zero. This remains open as BUG10. |
| FPU quiet NaN | Quiet NaN input incorrectly sets the readable invalid flag. This remains open as BUG11. |
| FPU NaN payload | NaN results use a canonical encoding and do not preserve an input payload. See [FPU_NOTES.md](doc/FPU_NOTES.md). |
| Standalone top peripheral path | `dsd8_top` ties peripheral read data to zero and ready high and leaves the peripheral request outputs open. The conformance harness connects the behavioral peripheral model instead. |
| Original course test source | The specification's I/O and integration tests T31 through T40 were not present in the checkout. The named files in that range are team FPU programs. |
| Verilator | Not available in this session, so Verilator lint was not run. |
| Synthesis timing | No synthesis timing tool was available. No clock frequency or physical critical path delay is reported. |
| Linux or macOS validation | Commands are supplied below, but this Windows session had no Linux shell, so those commands were not run here. |
| Waveform regeneration | The VCDs were converted to SVG with a temporary helper outside the repository. The directed assembly sources and converter were not retained in the source tree. |

## 17. How to run

Run commands from the project root. The following Windows PowerShell commands were checked with the installed Python and Icarus tools in this session.

```powershell
python scripts\run_unit_tests.py
python scripts\run_conformance.py
python scripts\run_conformance.py T05_addition_carry
python scripts\run_conformance.py T05_addition_carry --vcd build\checks\T05_addition_carry.vcd
```

The random ALU bench can be compiled and run directly:

```powershell
New-Item -ItemType Directory -Force build | Out-Null
& C:\iverilog\bin\iverilog.exe -g2005 -s tb_alu_random -o build\alu_random.vvp rtl\alu.v tb\tb_alu_random.v
& C:\iverilog\bin\vvp.exe build\alu_random.vvp
```

The `--vcd` command writes a raw waveform from Icarus for one checked in test. It does not recreate the report's SVG files. Recreating those figures requires reconstructing the scratch assembly cases and the temporary VCD to SVG converter.

Equivalent commands for Linux or macOS are:

```bash
python3 scripts/run_unit_tests.py
python3 scripts/run_conformance.py
python3 scripts/run_conformance.py T05_addition_carry
python3 scripts/run_conformance.py T05_addition_carry --vcd build/checks/T05_addition_carry.vcd
mkdir -p build
iverilog -g2005 -s tb_alu_random -o build/alu_random.vvp rtl/alu.v tb/tb_alu_random.v
vvp build/alu_random.vvp
```


## 18. Video

Video link: To be added.


## 19. References

| Reference | Basis |
|---|---|
| [DSD 8 Processor Project Specification](DSD8-Processor-Project-Specification.pdf) | Frozen architecture, requirements, milestone descriptions, trace contract and worked examples |
| Repository RTL, testbenches, scripts and programs | Implementation and verification evidence cited in this report |
| Icarus Verilog documentation | Tool used to compile and run the RTL |
| IEEE 754 floating point arithmetic standard | Binary16 format context for the team FPU add on |
| IEEE 1364 Verilog language reference | Verilog syntax and simulation model context |





