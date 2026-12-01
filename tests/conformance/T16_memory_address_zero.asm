; Address zero is a valid data-memory location.
LDI R0, 0x00
LDI R1, 0x5E
ST [R0], R1
LD R2, [R0]
HLT
