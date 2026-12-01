; BVC remains valid for an ordinary addition.
LDI R0, 0x10
LDI R1, 0x20
ADD R2, R0, R1
BVC TAKEN
LDI R3, 0xEE
TAKEN: HLT
