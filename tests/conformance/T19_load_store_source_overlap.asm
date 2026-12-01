; The address register and data register may be the same register.
LDI R0, 0x33
ST [R0], R0
LD R1, [R0]
HLT
