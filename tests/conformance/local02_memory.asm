; Local regression: data-memory store/load and zero initialization.
LDI R1, 0x20
LDI R2, 0xA5
ST [R1], R2
LD R3, [R1]
LDI R4, 0x00
LD R5, [R4]
HLT
