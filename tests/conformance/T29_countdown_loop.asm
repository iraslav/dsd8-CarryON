; A backward jump and compare form a finite countdown loop.
LDI R0, 0x05
LDI R1, 0x01
LOOP: SUB R0, R0, R1
BNE LOOP
HLT
