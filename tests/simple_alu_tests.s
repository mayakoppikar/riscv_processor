    .text
    .globl _start

_start:
    addi x1, x0, 7       # x1 = 7c A
    addi x2, x0, 5       # x2 = 5 B
    add  x3, x1, x2      # x3 = 12 C
    sub  x4, x3, x1      # x4 = 5  D
    xor  x5, x4, x1      # x5 = 2 E
    slli x6, x5, 2       # x6 = 8 F
    sub  x7, x2, x1      # x7 = 0xfffffffe (-2) G
    srai x8, x7, 1       # x8 = 0xffffffff (-1) H
    srli x9, x7, 1       # x9 = 0x7fffffff I
