; Local regression: carry, zero, sign, overflow and CMP branches.
LDI R1, 0xFF
LDI R2, 0x01
ADD R3, R1, R2
BEQ ZERO
HLT
ZERO: CMP R1, R2
BCC LESS
HLT
LESS: LDI R4, 0x7F
LDI R5, 0x01
ADD R6, R4, R5
BVS DONE
HLT
DONE: HLT
