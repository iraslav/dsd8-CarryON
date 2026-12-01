; Subtraction underflow wraps and clears carry.
LDI R0, 0x12
LDI R1, 0x42
SUB R2, R0, R1
HLT
