; BCS observes carry from an addition wrap.
LDI R0, 0xFF
LDI R1, 0x01
ADD R2, R0, R1
BCS TAKEN
LDI R3, 0xEE
TAKEN: HLT
