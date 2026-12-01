; BPL observes a non-negative result.
LDI R0, 0x07
LDI R1, 0x02
SUB R2, R0, R1
BPL TAKEN
LDI R3, 0xEE
TAKEN: HLT
