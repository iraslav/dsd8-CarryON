; Address 0xFF is independent from address zero.
LDI R0, 0xFF
LDI R1, 0x91
ST [R0], R1
LD R2, [R0]
HLT
