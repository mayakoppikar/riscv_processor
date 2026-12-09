    .text
    .globl _start

_start:
    addi x1, x0, 64      # Data address
    addi x2, x0, 41
    sw   x2, 0(x1)      # Memory[0x40] = 41

    addi x5, x0, 9      # Give x5 a different old value
    lw   x5, 0(x1)      # x5 = 41
    add  x6, x2, x5     # Must stall once, then x6 = 82

    lw   x7, 0(x1)      # x7 = 41
    addi x8, x0, 7      # Must proceed without a stall, x8 = 7