; 0x7F + 1 exercises signed positive overflow.
LDI R0, 0x7F
LDI R1, 0x01
ADD R2, R0, R1
HLT
