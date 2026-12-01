#!/usr/bin/env python3
"""Generate the team's authored T01-T40 DSD-8 conformance programs."""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "tests" / "conformance"


def fpu(a_low, a_high, b_low, b_high, operation, result_registers="R6,R7"):
    low_reg, high_reg = result_registers.split(",")
    return f"""\
; Team-authored binary16 FPU test: operation control {operation:#04x}.
LDI R0, {a_low:#04x}
LDI R1, {a_high:#04x}
OUT 0x50, R0
OUT 0x51, R1
LDI R0, {b_low:#04x}
LDI R1, {b_high:#04x}
OUT 0x52, R0
OUT 0x53, R1
LDI R0, {operation:#04x}
OUT 0x54, R0
WAIT: IN R2, 0x55
LDI R3, 0x02
AND R4, R2, R3
BEQ WAIT
IN {low_reg}, 0x56
IN {high_reg}, 0x57
HLT
"""


PROGRAMS = {
    "T01_reset_and_zero_register": """\
; Verify deterministic register setup after reset.
LDI R0, 0x00
LDI R1, 0xFF
XOR R2, R0, R1
HLT
""",
    "T02_immediate_bit_patterns": """\
; Exercise alternating and boundary immediate values.
LDI R0, 0x55
LDI R1, 0xAA
LDI R2, 0x80
LDI R3, 0x7F
HLT
""",
    "T03_register_copy_network": """\
; Copy values through different register positions without memory.
LDI R0, 0x19
MOV R1, R0
MOV R2, R1
MOV R3, R2
MOV R4, R3
HLT
""",
    "T04_nop_interleaving": """\
; NOPs must retire without changing architectural state.
LDI R0, 0x37
NOP
NOP
ADD R1, R0, R0
NOP
HLT
""",
    "T05_addition_carry": """\
; Addition wraps at 8 bits and sets carry.
LDI R0, 0xFF
LDI R1, 0x01
ADD R2, R0, R1
HLT
""",
    "T06_subtraction_without_borrow": """\
; Subtraction with a larger minuend keeps carry asserted.
LDI R0, 0x42
LDI R1, 0x12
SUB R2, R0, R1
HLT
""",
    "T07_subtraction_with_borrow": """\
; Subtraction underflow wraps and clears carry.
LDI R0, 0x12
LDI R1, 0x42
SUB R2, R0, R1
HLT
""",
    "T08_signed_overflow_positive": """\
; 0x7F + 1 exercises signed positive overflow.
LDI R0, 0x7F
LDI R1, 0x01
ADD R2, R0, R1
HLT
""",
    "T09_signed_overflow_negative": """\
; 0x80 - 1 exercises signed negative overflow.
LDI R0, 0x80
LDI R1, 0x01
SUB R2, R0, R1
HLT
""",
    "T10_logic_truth_table": """\
; Exercise all three binary logic operations.
LDI R0, 0x3C
LDI R1, 0xA5
AND R2, R0, R1
OR R3, R0, R1
XOR R4, R0, R1
HLT
""",
    "T11_shift_left_edges": """\
; Shift-left tests both a normal bit and the top-bit carry.
LDI R0, 0x01
SHL R1, R0
LDI R0, 0x80
SHL R2, R0
HLT
""",
    "T12_shift_right_edges": """\
; Logical shift-right must insert zero at bit seven.
LDI R0, 0x81
SHR R1, R0
SHR R2, R1
HLT
""",
    "T13_zero_flag_from_logic": """\
; A complementary XOR produces zero and updates Z.
LDI R0, 0xC3
XOR R1, R0, R0
LDI R2, 0x01
BEQ ZERO
LDI R3, 0xEE
ZERO: HLT
""",
    "T14_negative_flag_from_sub": """\
; A negative two's-complement result selects the BMI path.
LDI R0, 0x03
LDI R1, 0x05
SUB R2, R0, R1
BMI NEGATIVE
LDI R3, 0xEE
NEGATIVE: HLT
""",
    "T15_memory_round_trip": """\
; Store and load a byte through an address held in a register.
LDI R0, 0x2A
LDI R1, 0xD6
ST [R0], R1
LD R2, [R0]
HLT
""",
    "T16_memory_address_zero": """\
; Address zero is a valid data-memory location.
LDI R0, 0x00
LDI R1, 0x5E
ST [R0], R1
LD R2, [R0]
HLT
""",
    "T17_memory_address_top": """\
; Address 0xFF is independent from address zero.
LDI R0, 0xFF
LDI R1, 0x91
ST [R0], R1
LD R2, [R0]
HLT
""",
    "T18_memory_isolation": """\
; Two addresses retain independent values.
LDI R0, 0x10
LDI R1, 0x11
ST [R0], R1
LDI R0, 0x11
LDI R1, 0x22
ST [R0], R1
LDI R0, 0x10
LD R2, [R0]
LDI R0, 0x11
LD R3, [R0]
HLT
""",
    "T19_load_store_source_overlap": """\
; The address register and data register may be the same register.
LDI R0, 0x33
ST [R0], R0
LD R1, [R0]
HLT
""",
    "T20_compare_without_writeback": """\
; CMP changes flags but must not overwrite either source register.
LDI R0, 0x09
LDI R1, 0x09
CMP R0, R1
HLT
""",
    "T21_branch_equal": """\
; BEQ is taken after an equal comparison.
LDI R0, 0x44
CMP R0, R0
BEQ TAKEN
LDI R1, 0xEE
TAKEN: HLT
""",
    "T22_branch_not_equal": """\
; BNE is taken after a non-equal comparison.
LDI R0, 0x44
LDI R1, 0x45
CMP R0, R1
BNE TAKEN
LDI R2, 0xEE
TAKEN: HLT
""",
    "T23_branch_carry": """\
; BCS observes carry from an addition wrap.
LDI R0, 0xFF
LDI R1, 0x01
ADD R2, R0, R1
BCS TAKEN
LDI R3, 0xEE
TAKEN: HLT
""",
    "T24_branch_no_carry": """\
; BCC observes carry clear after a borrow.
LDI R0, 0x00
LDI R1, 0x01
SUB R2, R0, R1
BCC TAKEN
LDI R3, 0xEE
TAKEN: HLT
""",
    "T25_branch_negative": """\
; BMI observes the sign bit of a subtraction result.
LDI R0, 0x01
LDI R1, 0x02
SUB R2, R0, R1
BMI TAKEN
LDI R3, 0xEE
TAKEN: HLT
""",
    "T26_branch_positive": """\
; BPL observes a non-negative result.
LDI R0, 0x07
LDI R1, 0x02
SUB R2, R0, R1
BPL TAKEN
LDI R3, 0xEE
TAKEN: HLT
""",
    "T27_branch_overflow": """\
; BVS observes signed overflow from 0x7F + 1.
LDI R0, 0x7F
LDI R1, 0x01
ADD R2, R0, R1
BVS TAKEN
LDI R3, 0xEE
TAKEN: HLT
""",
    "T28_branch_no_overflow": """\
; BVC remains valid for an ordinary addition.
LDI R0, 0x10
LDI R1, 0x20
ADD R2, R0, R1
BVC TAKEN
LDI R3, 0xEE
TAKEN: HLT
""",
    "T29_countdown_loop": """\
; A backward jump and compare form a finite countdown loop.
LDI R0, 0x05
LDI R1, 0x01
LOOP: SUB R0, R0, R1
BNE LOOP
HLT
""",
    "T30_unconditional_jump": """\
; JMP skips a block and lands on the final instruction.
JMP TARGET
LDI R0, 0xEE
LDI R1, 0xEE
TARGET: LDI R2, 0x6B
HLT
""",
    "T31_fpu_add_binary16": fpu(0x00, 0x3E, 0x00, 0x40, 0x01),
    "T32_fpu_sub_binary16": fpu(0x00, 0x40, 0x00, 0x3E, 0x03),
    "T33_fpu_mul_binary16": fpu(0x00, 0x3E, 0x00, 0x40, 0x05),
    "T34_fpu_negative_add": fpu(0x00, 0xBE, 0x00, 0x3E, 0x01),
    "T35_fpu_zero_multiply": fpu(0x00, 0x00, 0x00, 0x40, 0x05),
    "T36_fpu_infinity_input": fpu(0x00, 0x7C, 0x00, 0x40, 0x01),
    "T37_fpu_fractional_add": fpu(0x00, 0x3A, 0x00, 0x3A, 0x01),
    "T38_fpu_fractional_multiply": fpu(0x00, 0x38, 0x00, 0x38, 0x05),
    "T39_fpu_fractional_subtract": fpu(0x00, 0x3C, 0x00, 0x38, 0x03),
    "T40_fpu_result_and_status_reads": fpu(0x00, 0x3E, 0x00, 0x40, 0x01, "R4,R5"),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for path in OUT.glob("T*.asm"):
        path.unlink()
    for index, (stem, source) in enumerate(PROGRAMS.items(), start=1):
        assert stem.startswith(f"T{index:02d}_"), stem
        (OUT / f"{stem}.asm").write_text(source.rstrip() + "\n", encoding="ascii")
    print(f"Generated {len(PROGRAMS)} authored conformance programs in {OUT}")


if __name__ == "__main__":
    main()
