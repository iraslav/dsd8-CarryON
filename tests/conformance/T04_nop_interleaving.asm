; NOPs must retire without changing architectural state.
LDI R0, 0x37
NOP
NOP
ADD R1, R0, R0
NOP
HLT
