; Addition wraps at 8 bits and sets carry.
LDI R0, 0xFF
LDI R1, 0x01
ADD R2, R0, R1
HLT
