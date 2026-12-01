; JMP skips a block and lands on the final instruction.
JMP TARGET
LDI R0, 0xEE
LDI R1, 0xEE
TARGET: LDI R2, 0x6B
HLT
