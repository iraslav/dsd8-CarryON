; A complementary XOR produces zero and updates Z.
LDI R0, 0xC3
XOR R1, R0, R0
LDI R2, 0x01
BEQ ZERO
LDI R3, 0xEE
ZERO: HLT
