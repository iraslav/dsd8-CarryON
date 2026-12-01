; Binary16 1.5 + 2.0 = 3.5.
; Values are written little-endian through the FPU register map.
LDI R0, 0x00
LDI R1, 0x3E
OUT 0x50, R0
OUT 0x51, R1
LDI R1, 0x00
LDI R2, 0x40
OUT 0x52, R1
OUT 0x53, R2
LDI R1, 0x01
OUT 0x54, R1
WAIT: IN R3, 0x55
LDI R4, 0x02
AND R5, R3, R4
BEQ WAIT
IN R6, 0x56
IN R7, 0x57
HLT
