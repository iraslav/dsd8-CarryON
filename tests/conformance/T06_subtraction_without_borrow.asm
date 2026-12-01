; Subtraction with a larger minuend keeps carry asserted.
LDI R0, 0x42
LDI R1, 0x12
SUB R2, R0, R1
HLT
