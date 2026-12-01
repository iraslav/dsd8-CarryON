; Two addresses retain independent values.
LDI R0, 0x10
LDI R1, 0x11
ST [R0], R1
LDI R0, 0x11
LDI R1, 0x22
ST [R0], R1
LDI R0, 0x10
LD R2, [R0]
LDI R0, 0x11
LD R3, [R0]
HLT
