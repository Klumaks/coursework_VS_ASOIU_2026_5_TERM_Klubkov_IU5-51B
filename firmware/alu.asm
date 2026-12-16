; A=0 means idle. Host holds B and C until D acknowledges.
LDI R1, 0x80
LDI R2, 0x81
LDI R3, 0x82
LDI R4, 0x83
wait: LOAD R5, [R1]
BEQ R5, R0, wait
LOAD R6, [R2]
LOAD R7, [R3]
LDI R2, 1
BEQ R5, R2, plus
LDI R2, 2
BEQ R5, R2, minus
LDI R2, 3
BEQ R5, R2, band
LDI R2, 4
BEQ R5, R2, bor
XOR R6, R7
JUMP reply
plus: ADD R6, R7
JUMP reply
minus: SUB R6, R7
JUMP reply
band: AND R6, R7
JUMP reply
bor: OR R6, R7
reply: STORE R6, [R4]
LDI R2, 0x81
JUMP wait
