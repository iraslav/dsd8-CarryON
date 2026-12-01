; CMP changes flags but must not overwrite either source register.
LDI R0, 0x09
LDI R1, 0x09
CMP R0, R1
HLT
