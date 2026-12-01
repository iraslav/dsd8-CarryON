; BMI observes the sign bit of a subtraction result.
LDI R0, 0x01
LDI R1, 0x02
SUB R2, R0, R1
BMI TAKEN
LDI R3, 0xEE
TAKEN: HLT
