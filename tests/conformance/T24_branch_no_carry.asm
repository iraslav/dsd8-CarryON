; BCC observes carry clear after a borrow.
LDI R0, 0x00
LDI R1, 0x01
SUB R2, R0, R1
BCC TAKEN
LDI R3, 0xEE
TAKEN: HLT
