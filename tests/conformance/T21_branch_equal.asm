; BEQ is taken after an equal comparison.
LDI R0, 0x44
CMP R0, R0
BEQ TAKEN
LDI R1, 0xEE
TAKEN: HLT
