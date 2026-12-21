# DSD 8 Processor

**Digital System Design Project Report**

## Project team

| Project information | Details |
|---|---|
| Team member A | Manav Dev · Student ID: 133-23-0040 |
| Team member B | Waqar Hussain · Student ID: 133-23-0011 |
| Team member C | Junaid Ahmad · Student ID: 133-23-0015 |
| Instructor | Name: Dr. Muhammad Asim Ali Samejo |
| Add on | IEEE 754 binary16 floating point unit (FPU) |

| Manav Dev | Waqar Hussain | Junaid Ahmad |
|---|---|---|
| <img src="doc/img/manav.jpeg" alt="Manav Dev" width="180"> | <img src="doc/img/Waqar.jpg" alt="Waqar Hussain" width="180"> | <img src="doc/img/Junaid.jpeg" alt="Junaid Ahmad" width="180"> |

Figure 1 identifies the project team members.

**Figure 1. Team members.**

<div style="page-break-after: always;"></div>

## Executive summary

DSD 8 is an 8 bit Harvard processor implemented in Verilog. It fetches 16 bit instructions from instruction memory, reads and writes byte data, and communicates with peripherals through a 256 port I/O interface. This report explains the baseline processor, its measured instruction behavior, and the team FPU add on, which is accessed through memory mapped I/O rather than added to the processor instruction set.

The report uses a concrete processor example to connect the architecture to observable behavior: `LDI R0,0x7F`, `LDI R1,0x01`, then `ADD R2,R0,R1`. The architectural diagrams explain which modules participate, while the ADD timing figure shows the resulting value and flags from simulation. The FPU section follows the same approach: it describes the binary16 model, RTL datapaths and control, software port protocol, and verification evidence.

Video Presentation link: [Watch the DSD 8 demonstration on YouTube](https://youtu.be/_AQqpb4cYHA?si=q1IBdfSD4UKX0u_2).

Project webpage: [View the DSD8 project report](https://junaid-20.github.io/DSD8-Report/).

### Summary of results

Table 1 summarizes the verified project results and points to the detailed evidence.

**Table 1. Summary of results.**

| Area | Result | Evidence |
|---|---|---|
| Unit benches | 14 of 14 passed | Section 12 |
| Conformance programs | 48 of 48 passed | Section 13 |
| Main timing trace | 21 retired instructions match the golden trace | [`doc/TIMING.md`](doc/TIMING.md) |
| FPU operations | Binary16 add, subtract, and multiply; three cycles each | Section 7 and [`doc/FPU_NOTES.md`](doc/FPU_NOTES.md) |
| Synthesis | Existing Yosys findings, not rerun for this report | [`doc/SYNTHESIS.md`](doc/SYNTHESIS.md) |

## Contents

- [Executive summary](#executive-summary)
1. [Introduction](#1-introduction)
2. [Team and task delegation](#2-team-and-task-delegation)
3. [Project implementation Gantt chart](#3-project-implementation-gantt-chart)
4. [Tools](#4-tools)
5. [System design requirements](#5-system-design-requirements)
6. [Architecture and instruction timing](#6-architecture-and-instruction-timing)
7. [Additional part: binary16 FPU](#7-additional-part-binary16-fpu)
8. [RTL synthesis](#8-rtl-synthesis)
9. [Process of development](#9-process-of-development)
10. [Reported bugs and resolutions](#10-reported-bugs-and-resolutions)
11. [Test bench design strategy](#11-test-bench-design-strategy)
12. [Performance on our design test benches](#12-performance-on-our-design-test-benches)
13. [Performance on other designed test benches](#13-performance-on-other-designed-test-benches)
14. [Performance analysis and possible improvements](#14-performance-analysis-and-possible-improvements)
15. [Key takeaways and challenges](#15-key-takeaways-and-challenges)
16. [How to run](#16-how-to-run)
17. [References](#17-references)


## 1. Introduction

The goal is to implement the DSD 8 processor described by the course specification and to integrate independently developed modules without changing the frozen architecture.

The central example in this report is the ADD sequence `LDI R0,0x7F`, `LDI R1,0x01`, and `ADD R2,R0,R1`. It connects instruction fields and module responsibilities to an observable result, R2=`0x80` with ZNCV=`0101`. Figure 4 presents the system modules; Figure 6 illustrates instruction paths; Figure 8 shows the measured ADD sequence. Figure 6 is an explanatory module flow, not a second timing capture of the same program.

Table 2 summarizes the processor dimensions used throughout this report.

**Table 2. Architectural summary.**

| Architectural item | Specification |
|---|---|
| Instruction set | 16 opcodes |
| General purpose registers | 8 registers, each 8 bits |
| Instruction memory | 512 words, each 16 bits |
| Data memory | 256 bytes |
| I/O address space | 256 ports |
| Flags | Z, N, C, V |

The specification freezes instruction behavior, module interfaces, reset behavior, I/O rules, and the retirement trace format. That common contract lets independently developed modules work together and lets the supplied harness compare observable behavior consistently.

Verification has three layers. Unit benches check individual modules, a constrained random test checks the ALU, and the conformance runner executes programs in both the Python reference simulator and the RTL. The runner compares retirement traces in order. A matching trace is strong evidence for the tested programs, but does not prove behavior for inputs that were not tested.

## 2. Team and task delegation

The cover page identifies the team and course context. Table 3 records module ownership.

**Table 3. Team members and RTL ownership.**

| Member | Name | Student ID | RTL ownership |
|---|---|---|---|
| A | Manav Dev | 133-23-0040 | `prog_counter`, `instr_memory`, `instr_decoder` |
| B | Waqar Hussain | 133-23-0011 | `register_file`, `alu`, `flags_reg` |
| C | Junaid Ahmad | 133-23-0015 | `data_memory`, `control_unit`, `io_bus` |
| Shared | Team | — | `dsd8_cpu`, `dsd8_top`, system integration |
| Add on | Team | — | `fpu_top`, `fpu_add`, `fpu_mul` |

The ownership agreement assigns each member their module level bench. The report completion responsibilities are divided by the same areas:

Table 4 lists the report and verification responsibilities that have been agreed for this report.

**Table 4. Report and verification responsibility.**

| Member | Report and verification responsibility |
|---|---|
| A | Check the fetch, instruction memory, decoder, and program counter descriptions and screenshots. Supply any additional sources actually used for these topics and a personal reflection on this work. |
| B | Check the register file, ALU, flags, random test coverage, and associated waveforms. Confirm any individual contribution claims and provide a personal reflection. |
| C | Check control, data memory, I/O behavior, integration, and the reported test results. Confirm partner review status, tool usage, and a personal reflection. |
| Shared | Review the FPU add on, final report consistency, and references together. Attribute FPU implementation and testing contributions only after the team confirms them. |

This division assigns report follow up; it does not claim unrecorded individual contributions. The repository records shared CPU integration and module ownership, but does not attribute every test, FPU change, or document to an individual.

## 3. Project implementation Gantt chart

This is the planned course sequence from the repository deliverables plan. It shows course weeks rather than calendar dates. Actual completion dates and individual progress are not recorded here.

```mermaid
gantt
title Planned course milestones
dateFormat X
axisFormat Week %W
section Planned work
M1 Architecture and ownership :m1, 0, 1w
M2 Decoder and datapath :m2, after m1, 1w
M3 Remaining modules and integration :m3, after m2, 1w
M4 Initial conformance groups :m4, after m3, 1w
M5 Full tests and verification report :m5, after m4, 1w
M6 Top level demo and final report :m6, after m5, 1w
```

Figure 2 shows the planned course sequence. It records planned weeks, not completion dates.

**Figure 2. Planned course milestones.**

Table 5 lists the planned course milestones.

**Table 5. Planned course milestones.**

| Milestone | Course week | Planned focus |
|---|---:|---|
| M1 | 11 | Architecture, ownership, repository setup |
| M2 | 12 | Instruction decoder, register file, ALU |
| M3 | 13 | Remaining modules, CPU integration, initial conformance |
| M4 | 14 | Processor test groups and bug logging |
| M5 | 15 | Full test suite and verification report |
| M6 | 16 | Top level demonstration and final report |


## 4. Tools

The versions below were checked in the validation environment for this report. The repository scripts compile and run the RTL with Icarus Verilog and VVP.

Table 6 identifies the tools used for development and verification.

**Table 6. Tools used for development and verification.**

| Tool | Version or status | Use |
|---|---|---|
| Icarus Verilog | 12.0 devel | Compile RTL and Verilog test benches |
| VVP | 12.0 devel | Run compiled simulations |
| GTKWave | 3.3.100 | Inspect VCD waveforms; module screenshots are in `doc/img/Waveforms/` |
| Python | 3.10.0 | Run the assembler, reference simulator, and test runners |
| VS Code | Used as the project editor; version not recorded | Edit and inspect project files |
| ModelSim | Not recorded as used | No version is listed in the project materials |
| EDA Playground | Not recorded as used | No version is listed in the project materials |

The project also includes scripts for running module tests, conformance programs, and module waveforms. The exact commands are in [How to run](#16-how-to-run).

## 5. System design requirements

The table summarizes the requirement areas in the specification and the RTL that implements them. It is a guide to the design, not a replacement for the specification.

Table 7 maps the requirement areas to their principal implementation modules.

**Table 7. Architectural requirements and implementation.**

| Requirement | What it requires | Main implementation |
|---|---|---|
| R1 | Eight general purpose byte registers | `register_file` |
| R2 | R0 is writable and is not a constant register | `register_file` |
| R3 | Only the specified arithmetic, logic, shift, and compare operations update flags | `alu`, `flags_reg`, `dsd8_cpu` |
| R4 | 512 read only 16 bit instruction words loaded from an image | `instr_memory` |
| R5 | 256 byte addressed data memory | `data_memory` |
| R6 | Reset architectural state to its specified values | PC, registers, flags, CPU; data memory limitation is described below |
| R7 | Synchronous active low reset | Stateful modules with reset inputs |
| R8 | HLT stops instruction execution and retires once | `dsd8_cpu` |
| R9 | Architectural state remains unchanged after halt | `dsd8_cpu` |
| R10 | Reserved instruction fields are emitted as zero by the assembler | `tools/dsd8asm.py` |
| R11 | IN and OUT use the ready handshake | `dsd8_cpu`, `io_bus` |
| R12 | Preserve specified module names, port names, and widths | RTL module interfaces |
| R13 | Retire each completed instruction once and in order | `dsd8_cpu` |
| R14 | Two combinational register reads and one clocked write; same cycle read sees old data | `register_file` |
| R15 | Combinational ALU with shared 9 bit adder for ADD, SUB, and CMP | `alu` |
| R16 | Clear all data memory bytes on reset | Open limitation: the module has no reset port |
| R17 | Branch decisions use flags and load the PC only for a taken branch | `control_unit`, `dsd8_cpu` |
| R18 | Select the correct source register for each instruction, including ST | `dsd8_cpu` |
| R19 | Hold I/O request and data stable until ready; do not update architectural state while waiting | `dsd8_cpu` |
| R20 | A peripheral asserts ready only for an active request | `io_bus`, `sim/peripherals.v` |
| R21 | Unmapped reads return zero, unmapped writes are discarded, and no unmapped request waits forever | `io_bus`, `sim/peripherals.v` |
| R22 | Write one trace record for each retired instruction, including HLT | CPU retirement interface and `tb/tb_dsd8.v` |
| R23 | Trace data fields are zero when the matching write enable is low | CPU retirement registers |
| R24 | Provide self checking module tests, constrained random ALU tests, and a verification account | `tb/`, `scripts/`, this report |
| R25 | Report coverage of required corner operands in both ALU inputs | `tb/tb_alu_random.v` |

### Instruction formats

The instruction word uses R, I, M, J, and P formats.

![DSD 8 instruction formats](doc/img/dsd8_instruction_formats.svg)

Figure 3 summarizes the five instruction formats used by the decoder.

**Figure 3. DSD 8 instruction formats.**

The carry convention is important for subtraction. C is one when an addition carries out. For SUB and CMP, C is one when there is no borrow.

Table 8 defines the meanings of the four processor flags.

**Table 8. Processor flag meanings.**

| Flag | Meaning |
|---|---|
| Z | Result is zero |
| N | Result bit 7 is one |
| C | Carry out; for subtraction and compare, no borrow |
| V | Signed overflow |

ADD, SUB, AND, OR, XOR, SHL, SHR, and CMP update flags. Other instructions leave flags unchanged.

### I/O interface

The bus selects local devices, forwards peripheral requests, and decodes the optional FPU ports. The I/O request remains active until the selected device is ready.

Table 9 lists the mapped I/O ports, including the team FPU add on.

**Table 9. Memory mapped I/O ports.**

| Address | Name | Access | Use |
|---|---|---|---|
| `0x00` | SWITCHES | Read | Eight switch inputs |
| `0x01` | BUTTONS | Read | Five button inputs |
| `0x02` | LEDS | Write | Eight latched LED outputs |
| `0x10` | SEG_VALUE | Write | Seven segment display value |
| `0x11` | SEG_ENABLE | Write | Display digit enable mask |
| `0x20` | UART_TX | Write | UART transmit data |
| `0x21` | UART_RX | Read | UART received data |
| `0x22` | UART_STATUS | Read | UART status |
| `0x30` | TIMER_COUNT | Read | Timer count |
| `0x31` | TIMER_CTRL | Write | Timer control |
| `0x40` | SLOW_ECHO | Read or write | Delayed test peripheral |
| `0x50` to `0x57` | FPU | Read or write | Team add on, described in Section 7 |

R20 requires ready to be asserted only during an active read or write request. R21 requires unmapped reads to return zero, unmapped writes to be discarded, and no request to wait forever. The bus returns low ready when neither request is active. The FPU uses an immediate ready response; the peripheral range waits only on `periph_ready`.

## 6. Architecture and instruction timing

### System architecture

![DSD 8 system architecture](Images/dsd8_architecture.svg)

Figure 4 shows the processor modules and their top level connections to memory, I/O, peripherals, and the FPU. The figure is a system overview; Table 9 is the detailed reference for mapped port addresses.

**Figure 4. DSD 8 system architecture.**

![GTKWave top level testbench capture](doc/img/Waveforms/dsd8%20top.png)

Figure 5 is the top level testbench capture. It shows clock, reset, halt, I/O request and ready, retirement, and FPU busy and done signals.

**Figure 5. Top level I/O and FPU status testbench signals.**

The instruction fetch path reads one word from instruction memory. The decoder splits the word into fields. The register file supplies operands to the ALU and the writeback path returns a result to the register file. Data memory handles LD and ST. The CPU connects these modules and records the result of each completed instruction in its retirement fields.

```text
dsd8_top
  dsd8_cpu
    instr_decoder
    control_unit
    prog_counter
    register_file
    alu
    flags_reg
    data_memory
  instr_memory
  io_bus
  fpu_top
    fpu_add
    fpu_mul
```

Table 10 summarizes the responsibility of each processor and add on module.

**Table 10. Module responsibilities.**

| Module | Responsibility |
|---|---|
| `prog_counter` | Holds the 9 bit instruction address and increments, holds, or loads a branch address |
| `instr_memory` | Reads the instruction word from a 512 word image |
| `instr_decoder` | Exposes opcode, register, immediate, address, condition, and I/O direction fields |
| `register_file` | Provides two combinational reads and one clocked write |
| `alu` | Performs arithmetic, logic, compare, and shift operations |
| `flags_reg` | Stores Z, N, C, and V |
| `data_memory` | Provides byte reads and writes |
| `control_unit` | Provides combinational control outputs |
| `io_bus` | Selects local ports and forwards peripheral requests |
| `dsd8_cpu` | Integrates the datapath and handles request, halt, and retirement timing |
| `dsd8_top` | Connects the CPU, instruction memory, bus, and board inputs and outputs |

Ordinary instruction execution is observed at retirement. For I/O, the CPU keeps the request, port, and write data stable while waiting. The CPU uses its pending state to avoid changing architectural state until the request is acknowledged. The control unit is combinational; the CPU owns the pending I/O, halt, and retirement registers.

### Instruction flow

![Instruction execution and retirement flow](Images/dsd8_instruction_flow.svg)

Figure 6 follows an ADD, an ST, and a conditional BEQ through fetch, decode, control, execution, and update. The ADD path writes a register and flags, the ST path writes data memory without updating flags, and the branch path loads the target PC only when its condition is true. It illustrates how different instructions use the shared processor modules and produce their retirement effects. The three instruction examples explain module paths; they are not claimed to be one program or a measured waveform.

**Figure 6. Instruction execution and retirement flow.**

![GTKWave instruction memory testbench capture](doc/img/Waveforms/instruction%20memory.png)

Figure 7 is the saved instruction memory testbench capture. The displayed capture contains the clock signal only, so it does not show instruction address or data values.

**Figure 7. Instruction memory testbench capture with clock signal visible.**

### Execution waveforms

The timing diagrams below were generated from simulation VCD files and show the processor executing the report programs. The GTKWave screenshots are captures from separate module testbenches, so they show those modules' inputs, outputs, and selected internal signals. See [`doc/TIMING.md`](doc/TIMING.md) for instruction bytes, measured cycle counts, and trace comparison details.

#### ADD with flag update

![Simulation timing diagram for ADD flags and carry](doc/img/timing_add.png)

The program executes `LDI R0,0x7F`, `LDI R1,0x01`, and `ADD R2,R0,R1`, followed by `LDI R3,0xFF`, `LDI R4,0x01`, and `ADD R5,R3,R4`. These boundary values show signed overflow in the first addition and carry wrap in the second. The first result is R2=`0x80` with ZNCV=`0101`; the second is R5=`0x00` with ZNCV=`1010`. Figure 8 shows the two instruction sequences and resulting flags. Its cycle table is in [`doc/TIMING.md`](doc/TIMING.md).

**Figure 8. ADD flags and carry timing.**

![GTKWave ALU testbench capture](doc/img/Waveforms/alu.png)

Figure 9 shows the ALU example testbench flag outputs Z, N, C, and V.

**Figure 9. ALU flags testbench capture.**

![GTKWave register file testbench capture](doc/img/Waveforms/register%20files.png)

Figure 10 shows the register file capture. The loaded view contains only `clk`, `rst_n`, and `we`.

**Figure 10. Register file testbench capture with clock, reset, and write enable visible.**

![GTKWave flags register testbench capture](doc/img/Waveforms/flags%20reg.png)

Figure 11 shows the clock, reset, and flag write enable signals. The input and stored flag values are not displayed in this saved view.

**Figure 11. Flags register control signals.**

Table 11 records the selected instructions and observed arithmetic results.

**Table 11. Selected instruction events.**

| Cycle | Instruction | Observed change |
|---|---|---|
| 1 | `LDI R0,0x7F` | R0 becomes `0x7F` |
| 2 | `LDI R1,0x01` | R1 becomes `0x01` |
| 3 | `ADD R2,R0,R1` | R2 becomes `0x80`; ZNCV is `0101` |
| 4 | `LDI R3,0xFF` | R3 becomes `0xFF` |
| 5 | `LDI R4,0x01` | R4 becomes `0x01` |
| 6 | `ADD R5,R3,R4` | R5 becomes `0x00`; ZNCV is `1010` |

#### Store then load

![Simulation timing diagram for storing then loading the same address](doc/img/timing_st_ld.png)

The program executes `LDI R0,0x20` and `LDI R1,0xA5` to prepare an address and byte, then `ST [R0],R1` and `LD R2,[R0]`. Figure 12 shows the store writing `0xA5` to address `0x20`, followed by the load returning that value to R2. The store and load each complete in one cycle in this run.

**Figure 12. Store and load timing.**

![GTKWave data memory testbench capture](doc/img/Waveforms/Data%20memory.png)

Figure 13 shows the data memory testbench capture used to check its interface.

**Figure 13. Data memory testbench capture.**

#### Branch taken and not taken

![Simulation timing diagram for CMP, taken BCS, and not taken BEQ](doc/img/timing_cmp_branch.png)

The executed sequence loads 5 and 3, runs `CMP R0,R1`, and takes `BCS CARRY_TAKEN` to skip the next instruction. It then loads 1 and 2, compares them, and executes `BEQ BAD_EQUAL` with Z clear, so the branch falls through. Figure 14 shows both branch outcomes and the changed program counter. Each executed instruction in this sequence takes one cycle in this run; the cycle table is in [`doc/TIMING.md`](doc/TIMING.md).

**Figure 14. CMP and branch timing.**

![GTKWave program counter testbench capture](doc/img/Waveforms/program%20counter.png)

Figure 15 shows the program counter testbench controls for reset, increment, hold, and branch target loading.

**Figure 15. Program counter testbench capture.**

![GTKWave control unit testbench capture](doc/img/Waveforms/control%20unit.png)

Figure 16 shows the clock, reset, ready input, program counter controls, register and memory write enables, I/O controls, flag write enable, halt, and retirement signals.

**Figure 16. Control unit output signals.**

![GTKWave instruction decoder testbench capture](doc/img/Waveforms/instr%20decoder.png)

Figure 17 is the decoder testbench capture. The loaded view contains only `io_dir`, so it does not display the other decoded fields.

**Figure 17. Instruction decoder testbench capture with I/O direction visible.**

#### IN and OUT

![Simulation timing diagram for SWITCHES input and LEDS output](doc/img/timing_in_out.png)

The program executes `IN R3,0x00` to read SWITCHES, then `OUT 0x02,R3` to write the value to LEDS. With the switches set to `0x5A`, R3 and the LED output become `0x5A` after the respective ready handshakes. Each I/O instruction takes two cycles in this run. Figure 18 shows the requests, completion, and value transfer; the cycle table is in [`doc/TIMING.md`](doc/TIMING.md).

**Figure 18. SWITCHES input and LEDS output timing.**

![GTKWave I/O bus testbench capture](doc/img/Waveforms/io%20bus.png)

Figure 19 shows read and write requests, ready signals, and peripheral and FPU forwarding enables. Port and data values are not displayed in this saved view.

**Figure 19. I/O bus request and routing signals.**

#### Slow I/O and halt

![Simulation timing diagram for the SLOW_ECHO request](doc/img/timing_stall.png)

The X04 program executes `OUT 0x40,R2` and then `IN R3,0x40` on the SLOW_ECHO port. The selected peripheral delays differ for the two requests, and the CPU holds each request while `io_ready` is low. Figure 20 shows the wait and completion edges; the counts are specific to this run, not fixed instruction latencies. The cycle observations are in [`doc/TIMING.md`](doc/TIMING.md).

**Figure 20. SLOW_ECHO timing.**

![Simulation timing diagram for HLT](doc/img/timing_hlt.png)

The capture shows the final `LD R2,[R0]`, `IN R3,0x00`, and `OUT 0x02,R3`, followed by `HLT` at PC `0x015`. Figure 21 shows the I/O requests complete, HLT retire once, and `halted` assert with no later instruction retirement. HLT takes one cycle in this run.

**Figure 21. HLT timing.**

Together, Figures 20 and 21 show two different completion conditions: a slow peripheral holds the CPU until ready, while HLT completes as an instruction and then prevents further retirement.

#### Open the timing signals in GTKWave

The matching GTKWave save files load the VCD signals used by each diagram in the same row order. From the repository root, run one command at a time:

```powershell
gtkwave .\doc\gtkwave_timing\timing.vcd .\doc\gtkwave_timing\timing_add.gtkw
gtkwave .\doc\gtkwave_timing\timing.vcd .\doc\gtkwave_timing\timing_cmp_branch.gtkw
gtkwave .\doc\gtkwave_timing\timing.vcd .\doc\gtkwave_timing\timing_st_ld.gtkw
gtkwave .\doc\gtkwave_timing\timing.vcd .\doc\gtkwave_timing\timing_in_out.gtkw
gtkwave .\doc\gtkwave_timing\timing.vcd .\doc\gtkwave_timing\timing_hlt.gtkw
gtkwave .\doc\gtkwave_timing\slow.vcd .\doc\gtkwave_timing\timing_stall.gtkw
```

The SLOW_ECHO session also loads `io_port`, `io_wdata`, and the peripheral ready signal. GTKWave shows these source signals; the instruction band labels and combined retire RF write labels in the PNGs are annotations drawn by the timing script, not separate VCD signals.

![GTKWave CPU testbench capture](doc/img/Waveforms/dsd8%20cpu.png)

Figure 22 shows clock, reset, I/O request and ready, pending read state, register and memory retirement enables, retirement, and halt status.

**Figure 22. CPU request and retirement signals.**

## 7. Additional part: binary16 FPU

The FPU is a team add on outside the frozen processor instruction set. It adds no instruction and is reached only through the I/O ports. Its purpose is to let a program provide two binary16 operands, request addition, subtraction, or multiplication, and read the binary16 result and status. This section describes both the software model used by the project and the RTL hardware that implements the add on.

Figure 23 shows the boundary between the FPU and the processor. The CPU issues ordinary I/O reads and writes; `io_bus` decodes the FPU address range and forwards the active request. The FPU does not connect to the CPU datapath as an instruction execution unit.

![FPU architecture](doc/img/dsd8_fpu_architecture.svg)

**Figure 23. The FPU is reached from the processor through the memory mapped I/O bus.**

The hardware has three main parts. `fpu_top` is the interface and control block: it stores the operands and operation code, exposes the port read data and status, tracks the busy countdown, and commits the selected result and exception flags. `fpu_add` is a combinational arithmetic unit that performs both addition and subtraction, selected by its `sub` input. `fpu_mul` is a separate combinational multiplier. Both arithmetic units receive the stored operands continuously; `fpu_top` selects the operation's result when it commits the answer. Figure 24 shows this shared operand path and result selection.

![FPU arithmetic internals](doc/img/dsd8_fpu_internals.svg)

**Figure 24. The add and multiply datapaths operate from the stored operands, and the control block commits the selected result and flags.**

Inside `fpu_add`, the RTL extracts sign, exponent, and fraction fields, supplies the hidden bit for normal values, and uses no hidden bit for subnormals. Subtraction is implemented by flipping the sign of operand B before combining the signed significands. The significands are shifted to a common exponent, combined, and passed to the packing logic. The packing logic finds the leading one, normalizes the magnitude, rounds it, and forms the sign, exponent, and fraction fields. `rounded_right` performs right shift rounding to nearest, ties to even. `pack_value` generates the binary16 bits, while `pack_inexact` detects nonzero bits discarded during packing.

Inside `fpu_mul`, the sign is the XOR of the operand signs. After unpacking, the two significands are multiplied as integers, producing the product used by the packer. The effective exponents are combined and the scales of the two significands are accounted for in the product base. The result then follows the same broad stages of normalization, rounding, and packing. The multiply module also has its own `rounded_right`, `pack_value`, and `pack_inexact` functions.

These are combinational arithmetic paths, while the port registers and operation state are sequential state in `fpu_top`. Thus the arithmetic result is formed from the current stored operands, but software sees it as a completed operation only after the control block's three cycle protocol. The existing synthesis findings show that `fpu_top` contains the operand, result, status, and control state, while `fpu_add` and `fpu_mul` account for the two arithmetic datapaths; see [RTL synthesis](#8-rtl-synthesis) and [`doc/SYNTHESIS.md`](doc/SYNTHESIS.md).

### Software model and hardware relationship

The project has a functional FPU model in [`tools/dsd8sim.py`](tools/dsd8sim.py), in addition to the RTL hardware. The model stores the same two 16 bit operands and result, maps the FPU ports, and converts the operand bit patterns with Python's `struct` binary16 format (`"e"`). It then uses Python arithmetic for the selected operation and packs the result back to binary16. The model uses a short countdown so the conformance program can poll a done status; it is intended to support functional program traces, not to reproduce the RTL's internal arithmetic stages or I/O bus timing. Its status model also does not expose the RTL's four exception flags. The RTL remains the implementation whose bus handshake, cycle timing, and arithmetic status are tested by the hardware benches.

At the assembly level, a program writes the low and high bytes of both operands, writes the operation and start bit, polls status, then reads the low and high result bytes. The exact register map and `local05_fpu.asm` polling example are given below in [Ports and software protocol](#ports-and-software-protocol).

### IEEE 754 binary16

IEEE 754 defines floating point encodings and arithmetic behavior, including signed zero, normalized and subnormal finite values, infinities, NaNs, rounding modes, and exception conditions. Binary16 is the 16 bit format used by this FPU: one sign bit, five exponent bits, and ten stored fraction bits. For a normal finite value, the encoded value is `(-1)^sign × 2^(exponent field − 15) × (1 + fraction / 1024)`. For a subnormal, it is `(-1)^sign × 2^-14 × (fraction / 1024)`, with no implicit leading one.

An exponent field of zero encodes signed zero when the fraction is zero, or a subnormal when it is nonzero. An exponent field of 31 encodes infinity when the fraction is zero and NaN when it is nonzero. The sign bit distinguishes positive and negative zero and gives the sign of finite values and infinities. These encodings extend the finite range below the smallest normal value and represent special results such as overflow and invalid operations.

Table 12 lists binary16 limits returned by `numpy.finfo(numpy.float16)` and checked against the field encodings used by the RTL.

**Table 12. Binary16 format and representable range.**

| Property | Value | Encoding or detail |
|---|---:|---|
| Sign bits | 1 | Bit 15 |
| Exponent bits | 5 | Bits 14 through 10; bias 15 |
| Fraction bits | 10 | Bits 9 through 0 |
| Significant bits | 11 | Ten stored bits plus the hidden one for normal values |
| Largest finite value | 65504 | `0x7BFF` |
| Smallest normal value | 0.00006103515625 | `2^-14`, `0x0400` |
| Smallest subnormal value | 0.000000059604644775390625 | `2^-24`, `0x0001` |
| Epsilon at one | 0.0009765625 | `2^-10`, `0x1400` |
| Decimal digits | 3 | NumPy `finfo` value |
| Special values | Signed zero, infinity, NaN | Exponent zero or 31 |

For finite values, binary16 represents both signs from the smallest subnormal magnitude, `2^-24`, through the largest finite magnitude, `65504`. The smallest normal magnitude is `2^-14`. Normal values have 11 bits of significand precision when the hidden bit is included, which corresponds to about three decimal digits; the spacing between 1 and the next larger representable value is `2^-10`.

The RTL implements binary16 add, subtract, and multiply with round to nearest, ties to even. It decodes and produces subnormals, signed zero inputs, infinities, and NaNs. Finite overflow produces signed infinity, and underflow can produce a subnormal or zero. Its exposed exception status is invalid, overflow, underflow, and inexact. This is a limited set of operations and status behavior rather than a complete implementation of every IEEE 754 operation and rule: there is no division or divide by zero flag, NaN payload and sign are not preserved because NaNs are packed as canonical quiet NaN `0x7E00`, and the adder packs an exact zero magnitude as positive zero, so some IEEE signed zero results have the wrong sign. The RTL also sets invalid for every NaN input, including a quiet NaN; that remains an open bug.

### Components and algorithms

Table 13 names the top level and arithmetic components plus the packing functions used by the two arithmetic units.

**Table 13. FPU component interfaces.**

| Component | Purpose | Inputs | Outputs |
|---|---|---|---|
| `fpu_top` | Stores operands and status, starts operations, and commits a result | `clk`, `rst_n`, `port`, `wdata`, `rd`, `wr` | `rdata`, `ready`, operands, result, busy, done, and exception flags |
| `fpu_add` | Performs add or subtract on binary16 operands | `a`, `b`, `sub` | Result, invalid, overflow, underflow, inexact |
| `fpu_mul` | Multiplies binary16 operands | `a`, `b` | Result, invalid, overflow, underflow, inexact |
| `rounded_right` | Shifts an integer right and rounds ties to even | Integer value and shift amount | Rounded integer value |
| `pack_value` | Normalizes a magnitude and builds the binary16 sign, exponent, and fraction | Magnitude, exponent base, sign | 16 bit binary16 value |
| `pack_inexact` | Detects discarded nonzero bits during packing | Magnitude and exponent base | Inexact flag |

The packing functions are local to the arithmetic modules, not separate RTL modules. The add and subtract algorithm is:

1. Split both operands into sign, exponent, and fraction, and flip B's sign for subtraction.
2. Handle NaN, infinity, and the zero pair before finite arithmetic.
3. Use the hidden bit for normal values and no hidden bit for subnormals.
4. Align the integer significands at a common exponent. For opposite signs, subtract the magnitudes through signed integer addition.
5. Normalize the resulting magnitude, round to nearest with ties to even, and pack a normal or subnormal result.
6. Set the overflow, underflow, and inexact outputs from the packed result and discarded bits.

The multiply algorithm is:

1. Split both operands and calculate the result sign as the XOR of operand signs.
2. Handle NaN, infinity times zero, infinity, and zero cases.
3. Build the two 11 bit significands, omitting the hidden bit for subnormals.
4. Multiply the significands to form the integer product and add the effective exponents, subtracting the two significand scales.
5. Normalize, round to nearest with ties to even, and pack the result.
6. Set overflow, underflow, and inexact from the packed result and discarded bits.

The code uses an integer remainder and halfway comparison to implement guard and tie handling. It does not carry separate guard, round, and sticky registers. The least significant retained bit selects the even result at an exact halfway point.

### Ports and software protocol

Table 14 gives the register map implemented by `fpu_top`.

**Table 14. FPU port map.**

| Port | Access | Function |
|---|---|---|
| `0x50` | Read and write | Operand A low byte |
| `0x51` | Read and write | Operand A high byte |
| `0x52` | Read and write | Operand B low byte |
| `0x53` | Read and write | Operand B high byte |
| `0x54` | Write | Start in bit 0; operation in bits 2:1 |
| `0x55` | Read | Busy bit 0, done bit 1, invalid bit 2, overflow bit 3, underflow bit 4, inexact bit 5 |
| `0x56` | Read | Result low byte |
| `0x57` | Read | Result high byte |

Operation codes are add `00`, subtract `01`, multiply `10`, and reserved `11`. `io_bus` selects the FPU only for addresses `0x50` through `0x57`. It gates `fpu_rd` and `fpu_wr` with the active request direction, routes the FPU read data to the CPU, and returns ready for an active request. Other ports are outside this decode range and cannot write the FPU registers.

An accepted start requires a write to `0x54`, bit 0 set, and `busy` clear. It clears done and exception flags and loads a two count. Two following rising edges decrement the counter. On the third edge, `fpu_top` commits the selected result and flags, clears busy, and sets done. Starts and register writes while busy are ignored. Reading the result before done returns the previous result. Reset is synchronous and active low; the operand, result, status, operation, and counter registers reset to zero.

This three cycle latency is visible to software. [`local05_fpu.asm`](tests/conformance/local05_fpu.asm) polls the done bit, so a timing change can change the program's behavior:

```asm
WAIT: IN R3, 0x55
LDI R4, 0x02
AND R5, R3, R4
BEQ WAIT
```

### Model and numeric checks

The Python model in [`tools/dsd8sim.py`](tools/dsd8sim.py) unpacks and packs values with Python's binary16 `struct` format and calculates the selected operation functionally. It uses a three instruction countdown for polling, but it does not model the RTL bus ready timing or all four exception flags. The model supports conformance trace generation; it is not cycle level evidence for the RTL arithmetic.

Two bit level examples were checked with NumPy binary16. For `1.5 + 2.0`, the inputs are `0x3E00` (`0 01111 1000000000`) and `0x4000` (`0 10000 0000000000`). Their integer significands are 1536 and 1024. The adder aligns them to a common base of minus ten, giving 1536 and 2048. Their sum is 3584, or `3.5` at that base. Normalization and rounding produce exponent field 16 and fraction `0x300`, so the packed result is `0x4300`. For `1.5 * 2.0`, the significand product is `1536 * 1024 = 1572864`, and the product base is minus nineteen. The exact value is `3.0`; normalization produces exponent field 16 and fraction `0x200`, so the packed result is `0x4200`. NumPy returns `0x4300` and `0x4200` for these operations.

Table 15 summarizes the standalone bench and the NumPy comparison performed for this report.

**Table 15. FPU test and numerical comparison results.**

| Check | Cases | Result |
|---|---:|---|
| `tb_fpu.v` | 11 directed operation cases | PASS in the unit bench run |
| NumPy add comparison | 10000 random pairs and 22 directed pairs | 599 random mismatches, all NaN encodings; 3 directed mismatches, 2 NaN encodings and one negative zero |
| NumPy subtract comparison | 10000 random pairs and 22 directed pairs | 603 random mismatches, all NaN encodings; 2 directed mismatches, one NaN encoding and one negative zero |
| NumPy multiply comparison | 10000 random pairs and 22 directed pairs | 605 random mismatches, all NaN encodings; 3 directed mismatches, all NaN encodings |

NumPy 2.2.6 was the reference, with seed `20261209`. Directed cases include zero, negative zero, one, largest finite, smallest normal and subnormal, infinity, NaN, `x - x`, overflow, and underflow. The NaN bit differences are the documented canonicalization limit. The negative zero differences are real bugs. The quiet NaN invalid flag is a separate control flag bug and is not included in result bit counts. No bug was fixed. See [`doc/FPU_NOTES.md`](doc/FPU_NOTES.md) for the complete findings and [`doc/SYNTHESIS.md`](doc/SYNTHESIS.md) for the existing FPU synthesis numbers.

The open negative zero result has low severity. Incorrect invalid status for a quiet NaN has medium severity. Canonical NaN encoding is a documented low severity limit, not a result arithmetic bug.

![GTKWave FPU top testbench capture](doc/img/Waveforms/fpu%20top.png)

Figure 25 shows the clock, reset, read and write enables, ready, start, busy, done, and exception status signals. Operands and result data are not displayed in this saved view.

**Figure 25. FPU top control and status signals.**

![GTKWave FPU add testbench capture](doc/img/Waveforms/fpu%20add.png)

Figure 26 shows the add and subtract control, busy and done state, and exception flags. Operand and result values are not displayed in this saved view.

**Figure 26. FPU add control and status signals.**

![GTKWave FPU multiply testbench capture](doc/img/Waveforms/fpu%20mul.png)

Figure 27 shows the multiply control, busy and done state, exception flags, and internal product. Operand values and the packed output are not displayed in this saved view.

**Figure 27. FPU multiply control and status signals.**

## 8. RTL synthesis

RTL synthesis translates Verilog into technology independent primitive cells. The carried forward findings report Yosys 0.71, git revision `b4c586fd3`, through `yowasp-yosys 0.71.0.0.post1285`. Synthesis was not rerun for this report. The prior report names `scripts/yosys_flow.ys` and describes `read_verilog`, hierarchy checks, `proc`, `opt`, `check -assert`, `synth -noabc`, and `stat`. That script is absent from this checkout, so its exact contents and options cannot be confirmed. This is an open reproducibility item listed at the end of the report.

The memory counts distinguish data storage from instruction storage. `data_memory` contains 256 by 8 storage and maps to 2048 DFFE cells and 2048 logical memory bits. `register_file` contains 8 by 8 storage and maps to 64 SDFFCE cells and 64 logical memory bits. `instr_memory` contains 512 by 16 initialized read only storage and reports 8192 logical memory bits. The `dsd8_cpu` total is 2112 memory bits because instruction memory belongs to `dsd8_top`.

Table 16 gives the carried forward processor module results.

**Table 16. Processor module synthesis findings.**

| Design | Cells | Flip flops | Memory bits | Latches | AND | XOR | MUX | Check |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| `alu` | 292 | 0 | 0 | 0 | 89 | 25 | 19 | 0 problems |
| `control_unit` | 122 | 0 | 0 | 0 | 35 | 0 | 7 | 0 problems |
| `data_memory` | 4656 | 2048 | 2048 | 0 | 560 | 0 | 2040 | 0 problems |
| `dsd8_cpu` | 5537 | 2187 | 2112 | 0 | 759 | 33 | 2258 | 0 problems |
| `io_bus` | 224 | 24 | 0 | 0 | 53 | 0 | 48 | 0 problems |
| `prog_counter` | 38 | 9 | 0 | 0 | 11 | 8 | 9 | 0 problems |
| `register_file` | 209 | 64 | 64 | 0 | 21 | 0 | 112 | 0 problems |
| `instr_memory` | 58 | 0 | 8192 | 0 | 0 | 0 | 56 | 0 problems |
| `instr_decoder` | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 problems |
| `flags_reg` | 4 | 4 | 0 | 0 | 0 | 0 | 0 | 0 problems |

Table 17 gives the carried forward FPU module results.

**Table 17. FPU module synthesis findings.**

| Design | Cells | Flip flops | Memory bits | Latches | AND | XOR | MUX | Check |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| `fpu_add` | 5595 | 0 | 0 | 0 | 1737 | 769 | 1627 | 0 problems |
| `fpu_mul` | 4509 | 0 | 0 | 0 | 1509 | 658 | 1267 | 0 problems |
| `fpu_top` | 9368 | 58 | 0 | 0 | 3182 | 1356 | 2478 | 0 problems |

Table 18 gives the carried forward integrated top result.

**Table 18. Integrated top synthesis findings.**

| Design | Cells | Flip flops | Memory bits | Latches | AND | XOR | MUX | Check |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| `dsd8_top` | 15096 | 2217 | 10304 | 0 | 3986 | 1398 | 4803 | 0 problems |

The cell counts include the reported flip flops. `fpu_top` contains 58 flip flops for its control, operand, result, and status state. The arithmetic datapaths are combinational in RTL: the reported `fpu_add` count is 5595 cells and `fpu_mul` is 4509, compared with 9368 for `fpu_top`, which includes state and selection logic. The integrated `dsd8_top` reports 15096 cells. These figures show the relative primitive counts in the existing synthesis results; they are not FPGA LUT or board resource counts. All checked designs report zero inferred latches and zero problems from `check -assert`. The 2217 top level flip flops are 28 fewer than the separate CPU and FPU top counts added together. The prior report attributes this difference to optimization when subhierarchy outputs are unconnected or unused; the available findings do not identify each removed register.

The ALU source shows a shared 9 bit adder for ADD, SUB, and CMP. Primitive cell totals do not prove a specific adder mapping, which is the limit of the evidence for R15. The prior report also records a comparison of the old and revised `fpu_add` normalization loops in a scratch testbench outside the repository. It tested 100 special pairs per operation and 200000 deterministic random pairs per operation for add and subtract, totaling 400200 pair operation cases, with zero differences in result and four flags. It records 14 of 14 unit benches and 48 of 48 conformance programs passing after that change. These are carried forward results, not tests rerun for this report.

No place and route, timing closure, clock frequency, power estimate, FPGA resource mapping, or synthesized netlist simulation is available. The logical memory bit counts do not establish block RAM inference. The synthesis counts are technology independent primitive cells, not FPGA LUTs. See [`doc/SYNTHESIS.md`](doc/SYNTHESIS.md), the single source of truth for these reported values.

![Yosys synthesis cells by module](doc/img/synthesis_cells.svg)

Figure 28 compares the existing reported primitive cell totals.

**Figure 28. Yosys synthesis cells by module.**

![Processor and FPU cell comparison](doc/img/processor_vs_fpu.svg)

Figure 29 compares processor and FPU top level counts using the existing findings.

**Figure 29. Processor logic compared with FPU top logic.**

The counts do not include place and route, timing closure, or power estimation. The ALU RTL shows the shared 9 bit adder required by R15, but the technology independent cell totals do not prove a specific adder mapping.

## 9. Process of development

The repository records separate module ownership and a staged verification plan. The implementation path is:

1. Define the frozen interfaces and module ownership.
2. Build the fetch and decode modules, register file, and ALU with unit benches.
3. Add flags, data memory, control, and I/O modules with their own benches.
4. Integrate the modules in `dsd8_cpu`.
5. Run the conformance harness against the Python reference simulator.
6. Connect the CPU and I/O bus in `dsd8_top`.
7. Add the memory mapped FPU and test programs without adding a processor opcode.

The module tests isolate small behavior. The conformance harness then checks the complete instruction path. The current module and test structure is visible in [`rtl/`](rtl/) and [`tb/`](tb/).

The repository bug log records two failed clocked control unit attempts. The first changed HLT trace timing and when the FPU status was sampled. The second passed the conformance suite recorded at the time but failed the frozen control unit bench, which expected combinational outputs. The final control unit remains combinational; the CPU owns request waiting, HLT timing, and retirement.

## 10. Reported bugs and resolutions

The authoritative issue list is [`BUGS.md`](BUGS.md). The table below highlights the implementation lessons. Open FPU findings remain open.

Table 19 summarizes the principal fixed and open findings.

**Table 19. Bug summary.**

| ID | Finding | How it was resolved |
|---|---|---|
| BUG01 | ADD, SUB, and CMP used separate arithmetic operators instead of the required shared adder | The ALU now selects `b` or its complement and uses one 9 bit sum |
| BUG02 | An ALU temporary was assigned only in selected branches | The incomplete temporary was removed and combinational outputs receive defaults |
| BUG03 | The CPU duplicated register, ALU, flags, and memory logic | The CPU now instantiates the separately tested modules |
| BUG04 | The first FSM asserted halted before the HLT trace line | Halt and retirement timing are handled in the CPU |
| BUG05 | The first FSM changed when `local05_fpu` sampled status | The final design keeps instruction timing and waits only for I/O readiness |
| BUG06 | The second clocked FSM conflicted with the frozen combinational control unit bench | The control unit remains combinational |
| BUG07 | The control unit had no direct IN or OUT direction input | The CPU maps the instruction direction bit and gates the request |
| BUG08 | Documentation described T09 as a memory test | The test is identified as signed overflow |
| BUG09 | Early control integration changed HLT and FPU timing | The CPU owns I/O pending, halt pending, and retirement timing |
| BUG10 | Add and subtract can lose the sign of a negative zero result | Open, not fixed |
| BUG11 | Quiet NaN input incorrectly sets invalid | Open, not fixed |

### Why the shared adder matters

R15 requires ADD, SUB, and CMP to use the same 9 bit adder. For subtraction and compare, the ALU adds the complement of the second operand and one. That convention makes C equal to one mean no borrow.

### What the control unit attempts taught us

The first attempt exposed an integration timing problem: halted became visible before the HLT retirement line. The FPU polling program also made timing changes observable. The second attempt showed that a design can pass program level checks and still violate a frozen unit bench interface. Keeping the controller combinational and moving sequence state into the CPU satisfies both boundaries.

## 11. Test bench design strategy

The verification uses three layers.

Table 20 distinguishes module, randomized ALU, and program trace checks.

**Table 20. Verification layers.**

| Layer | What it checks |
|---|---|
| Module unit benches | Individual modules and integrated wrappers |
| Constrained random ALU bench | ALU outputs, flags, corner inputs, and directed cases |
| Conformance programs | Python reference trace against RTL retirement trace |

The 14 self checking unit benches are:

Table 21 lists each unit bench and its target behavior.

**Table 21. Unit bench coverage.**

| Bench | Coverage |
|---|---|
| `tb_alu_example.v` | Directed ALU operations and flags |
| `tb_alu_random.v` | Seeded random operations and corner coverage |
| `tb_control_unit.v` | Opcode control and branch decisions |
| `tb_cpu.v` | CPU execution and retirement |
| `tb_data_memory.v` | Data memory reads and writes |
| `tb_dsd8_top.v` | Integrated top level behavior |
| `tb_flags_reg.v` | Flag reset, update, and hold |
| `tb_fpu.v` | FPU arithmetic, status, and timing |
| `tb_instr_decoder.v` | Instruction field decoding |
| `tb_instr_memory.v` | Instruction image reads |
| `tb_io_bus.v` | Port decode and ready behavior |
| `tb_module_smoke.v` | Basic module connectivity |
| `tb_prog_counter.v` | Reset, increment, branch, and hold |
| `tb_register_file.v` | Register reads, writes, reset, and same cycle behavior |

The constrained random ALU test uses seed `20261029`. It runs 12,000 pairs for each of eight operations, for 96,000 random pairs total. The run in this report found zero mismatches. It also checked 206 directed vectors for valid operations and 16 vectors for out of range operation codes.

The required corner byte values are `0x00`, `0x01`, `0x7F`, `0x80`, and `0xFF`. The table shows how many times each appeared as operand A and operand B. Each operation hit all 25 possible corner pairs.

Table 22 gives the measured corner operand coverage.

**Table 22. ALU corner operand coverage.**

| Operation | `00` A/B | `01` A/B | `7F` A/B | `80` A/B | `FF` A/B | Corner pairs |
|---|---:|---:|---:|---:|---:|---:|
| ADD | 925 / 887 | 980 / 944 | 894 / 927 | 962 / 893 | 912 / 901 | 25 / 25 |
| SUB | 948 / 963 | 951 / 934 | 948 / 916 | 956 / 939 | 894 / 922 | 25 / 25 |
| AND | 922 / 948 | 934 / 924 | 931 / 924 | 929 / 937 | 886 / 936 | 25 / 25 |
| OR | 892 / 888 | 903 / 920 | 937 / 879 | 907 / 898 | 895 / 940 | 25 / 25 |
| XOR | 953 / 1012 | 893 / 914 | 881 / 894 | 941 / 918 | 948 / 951 | 25 / 25 |
| SHL | 951 / 925 | 941 / 967 | 944 / 908 | 932 / 910 | 931 / 991 | 25 / 25 |
| SHR | 857 / 945 | 901 / 919 | 978 / 928 | 916 / 935 | 908 / 898 | 25 / 25 |
| CMP | 941 / 918 | 954 / 941 | 916 / 914 | 917 / 934 | 905 / 906 | 25 / 25 |

This is evidence for R25. It does not test every possible operand pair, every processor state, hardware timing, or synthesized timing.

## 12. Performance on our design test benches

The command `python scripts/run_unit_tests.py` ran each self checking bench and reported 14 passes.

Table 23 records the result for each bench.

**Table 23. Unit bench results.**

| Bench | Result |
|---|---|
| `tb_alu_example.v` | PASS |
| `tb_alu_random.v` | PASS |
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

The constrained random ALU run also passed with zero mismatches across 96,000 random operand pairs.

## 13. Performance on other designed test benches

The conformance runner executes assembly programs in the Python reference simulator and RTL harness, then compares their trace files. The suite run for this report passed all 48 programs.

Table 24 lists the program groups included in that run.

**Table 24. Conformance program groups.**

| Program group | Count | Result | Source |
|---|---:|---|---|
| Team programs T01 to T40 | 40 | 40 / 40 passed | `tests/conformance/README.md` identifies them as written for this implementation |
| Local regression programs | 6 | 6 / 6 passed | `local01` through `local06` |
| Specification worked examples | 2 | 2 / 2 passed | `sample01_multiply`, `sample02_popcount` |
| **Total** | **48** | **48 / 48 passed** | `scripts/run_conformance.py` |

`T09_signed_overflow_negative.asm` exercises signed negative overflow. The unwritten location read is covered by `local02_memory`.

The T31 to T40 files in this checkout exercise the team FPU. The conformance README identifies T01 to T40 as team authored programs. The original course T31 to T40 programs described as I/O and integration tests are not present in this checkout, so this result must not be presented as a run of those original files.

The retirement trace has ten fields: sequence, retired PC, instruction word, register write enable, register address, register data, memory write enable, memory address, memory data, and Z N C V flags after the instruction. Fields for disabled writes are zero.

```text
0001 000 105b 1 0 5b 0 00 00 0000
0002 001 e102 0 0 00 0 00 00 0000
0003 002 f000 0 0 00 0 00 00 0000
```

The first row records the LED value written by the demo program. The last row is the HLT instruction.

## 14. Performance analysis and possible improvements

Cycles per instruction is the number of active rising clock edges from the first edge after reset release through the edge where HLT retirement is visible, divided by the number of retired instructions. Each program was measured from the harness VCD and its RTL trace.

Table 25 contains the aggregate measurements across the 48 programs.

**Table 25. Measured processor performance.**

| Measure | Result |
|---|---:|
| Programs measured | 48 |
| Instructions retired | 512 |
| Active clock cycles | 618 |
| Weighted CPI | 1.207031 |
| Arithmetic mean of program CPI | 1.122707 |
| Minimum program CPI | 1.000 |
| Maximum program CPI | 1.800 |
| Program with the highest CPI | `local04_io` |

Table 26 gives representative per program cycle counts.

**Table 26. Example program cycle counts.**

| Example | Retired | Cycles | CPI |
|---|---:|---:|---:|
| `local01_boundaries` | 9 | 9 | 1.000 |
| `local04_io` | 5 | 9 | 1.800 |
| `local05_fpu` | 21 | 30 | 1.429 |
| `local06_top_demo` | 3 | 4 | 1.333 |
| `sample01_multiply` | 51 | 52 | 1.020 |
| `sample02_popcount` | 44 | 45 | 1.023 |
| `T31_fpu_add_binary16` through `T40_fpu_result_and_status_reads` | 21 each | 30 each | 1.429 |

***Note on CPI: CPI means cycles per instruction, so it is the total cycles divided by the instructions retired. The cycle count of a program is always a whole number, but CPI is an average, so it is usually not a whole number. Our CPU executes one instruction per cycle, so ordinary instructions have a CPI of 1.0. IN and OUT take 2 cycles, which raises the CPI of programs with I/O, for example 1.8 in local04_io. Across all 48 programs, 618 cycles for 512 retired instructions gives a weighted CPI of 1.207. CPI is counted in clock cycles, not time, because no clock frequency was measured.***

The higher program CPI comes from waiting for I/O and polling the FPU status port. A ready local port still uses the CPU request and completion sequence. SLOW_ECHO can add further wait cycles. Ordinary instructions in the tested straight line programs retire on consecutive cycles.

The longest evident combinational path from the RTL is instruction fetch and decode, register address selection, register read, ALU operation, writeback selection, and the register input. This describes the logic sequence in the source; it is not a gate depth or timing report. No synthesis timing tool was used, so no clock frequency or physical delay is claimed.

Table 27 records possible improvements and their expected tradeoffs.

**Table 27. Possible improvements.**

| Bottleneck | Possible improvement | Expected effect and tradeoff |
|---|---|---|
| Serial fetch, decode, execute, and writeback path | Pipeline the datapath | Could improve instruction throughput; adds hazard and retirement complexity |
| No ADD immediate instruction | Add an immediate arithmetic instruction | Could reduce instruction count; changes the frozen instruction set |
| No dedicated register move instruction | Add a move encoding | Could reduce instruction count; changes the frozen instruction set |
| One shared adder serves arithmetic and compare | Add a second adder | Could reduce contention in a redesigned datapath; costs area and changes the shared adder requirement |
| I/O stalls while waiting for ready | Keep the request protocol and improve peripheral latency | Could reduce wait cycles without changing CPU correctness |
| Data memory has no reset port | Revisit the memory interface or add reset support | Could satisfy R16 after reset; changes a frozen interface |

These are proposals, not implemented changes.

## 15. Key takeaways and challenges

As a team, we learned that module interfaces and the timing around them are both part of the architecture. A clocked control unit looked like a natural implementation choice, but it conflicted with the frozen combinational control unit bench. The final design keeps the controller combinational and puts sequence state in the CPU. This experience showed us why a design choice must satisfy both the module contract and the integrated instruction behavior.

The HLT trace issue showed why retirement timing must be checked at the integration boundary. HLT must appear once in the trace before the halted state prevents further work. The FPU polling program showed that an add on can expose CPU timing to software even when the FPU is reached only through I/O. We also learned that a functional Python model and a clocked RTL implementation answer different questions: the model helps compare instruction results, while simulation waveforms are needed to inspect request timing and status changes.

The golden trace is a useful safety net. It catches the first observable instruction where the RTL differs from the reference. It does not replace unit tests, corner cases, or hardware timing analysis. The ADD example reinforces this distinction: the trace checks the result and flags at retirement, while Figure 8 and its cycle table show when those values appear.

The data memory reset limitation remains open. Its initialization block sets the simulation start contents, but the module has no reset input to clear values on a later reset. The FPU negative zero and quiet NaN findings are also open. See [`BUGS.md`](BUGS.md) and [`doc/FPU_NOTES.md`](doc/FPU_NOTES.md).

These are team level lessons grounded in the documented controller attempts, FPU polling program, and verification results. The project materials do not record separate first person reflections from each member, so individual experiences are not attributed here.

## 16. How to run

Run commands from the repository root. On Windows PowerShell:

```powershell
python scripts\run_unit_tests.py
python scripts\run_conformance.py
python scripts\run_conformance.py T05_addition_carry
python scripts\run_conformance.py T05_addition_carry --vcd build\checks\T05_addition_carry.vcd
```

To run a single module bench and open GTKWave with the selected signals loaded:

```powershell
.\scripts\run_rtl_wave.ps1 -Module alu
```

Replace `alu` with a supported module name: `register_file`, `flags_reg`, `prog_counter`, `instr_decoder`, `instr_memory`, `data_memory`, `control_unit`, `io_bus`, `dsd8_cpu`, `dsd8_top`, `fpu_top`, `fpu_add`, or `fpu_mul`. Run one command at a time and close the GTKWave window before starting the next one. Files are created under `build\waves\<module>\`. `fpu_add` and `fpu_mul` use the shared `tb_fpu` bench.

To run the constrained random ALU bench directly:

```powershell
New-Item -ItemType Directory -Force build | Out-Null
& C:\iverilog\bin\iverilog.exe -g2005 -s tb_alu_random -o build\alu_random.vvp rtl\alu.v tb\tb_alu_random.v
& C:\iverilog\bin\vvp.exe build\alu_random.vvp
```

## 17. References

Table 28 lists the project and external references used to support this report.

**Table 28. References used in this report.**

| Reference | Use in this report |
|---|---|
| [`DSD8-Processor-Project-Specification.pdf`](DSD8-Processor-Project-Specification.pdf) | Frozen architecture, instruction formats, requirements, I/O behavior, milestones, and trace contract |
| [`rtl/`](rtl/) and [`tb/`](tb/) | Implemented modules and self checking tests |
| [`tools/dsd8asm.py`](tools/dsd8asm.py) and [`tools/dsd8sim.py`](tools/dsd8sim.py) | Program assembly and reference trace generation |
| [`tests/conformance/README.md`](tests/conformance/README.md) | Origin and purpose of the checked in test programs |
| [Icarus Verilog documentation](https://steveicarus.github.io/iverilog/) | Verilog compilation and simulation tool reference |
| [IEEE 754-2019 floating point arithmetic standard](https://standards.ieee.org/content/ieee-standards/en/standard/754-2019.html) | Binary16 format context for the team FPU |
| IEEE 1364 Verilog language reference | Verilog language and simulation semantics |

The repository does not record which external web pages individual members consulted during implementation. The links above are references for the tools and standards described here, not a record of each member's browsing history.



