; Verify deterministic register setup after reset.
LDI R0, 0x00
LDI R1, 0xFF
XOR R2, R0, R1
HLT
