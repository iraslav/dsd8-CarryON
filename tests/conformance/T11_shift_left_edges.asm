; Shift-left tests both a normal bit and the top-bit carry.
LDI R0, 0x01
SHL R1, R0
LDI R0, 0x80
SHL R2, R0
HLT
