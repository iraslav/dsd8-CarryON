; Store and load a byte through an address held in a register.
LDI R0, 0x2A
LDI R1, 0xD6
ST [R0], R1
LD R2, [R0]
HLT
