; 0x80 - 1 exercises signed negative overflow.
LDI R0, 0x80
LDI R1, 0x01
SUB R2, R0, R1
HLT
