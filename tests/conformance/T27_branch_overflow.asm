; BVS observes signed overflow from 0x7F + 1.
LDI R0, 0x7F
LDI R1, 0x01
ADD R2, R0, R1
BVS TAKEN
LDI R3, 0xEE
TAKEN: HLT
