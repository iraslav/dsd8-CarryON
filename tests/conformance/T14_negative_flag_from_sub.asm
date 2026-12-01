; A negative two's-complement result selects the BMI path.
LDI R0, 0x03
LDI R1, 0x05
SUB R2, R0, R1
BMI NEGATIVE
LDI R3, 0xEE
NEGATIVE: HLT
