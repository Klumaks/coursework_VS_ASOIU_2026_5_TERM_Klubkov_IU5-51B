; N, K are in RAM[0], RAM[1]
LDI R1, 0
LOAD R1, [R1]
LDI R2, 1
LOAD R2, [R2]
modulo: BLTU R2, R1, setup
SUB R2, R1
JUMP modulo
setup: LDI R3, 0x20
LDI R4, 0x40
ADD R4, R2
LDI R5, 0x40
ADD R5, R1
LDI R6, 1
copy: LOAD R2, [R3]
STORE R2, [R4]
ADD R3, R6
ADD R4, R6
SUB R1, R6
BEQ R1, R0, done
BEQ R4, R5, wrap
JUMP copy
wrap: LDI R4, 0x40
JUMP copy
done: HALT
