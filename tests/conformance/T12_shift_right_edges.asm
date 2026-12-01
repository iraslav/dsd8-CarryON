; Logical shift-right must insert zero at bit seven.
LDI R0, 0x81
SHR R1, R0
SHR R2, R1
HLT
