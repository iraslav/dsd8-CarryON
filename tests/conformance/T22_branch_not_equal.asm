; BNE is taken after a non-equal comparison.
LDI R0, 0x44
LDI R1, 0x45
CMP R0, R1
BNE TAKEN
LDI R2, 0xEE
TAKEN: HLT
