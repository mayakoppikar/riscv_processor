    .text
    .globl _start

_start:
    addi x2, x0, 4
    addi x4, x0, 64
    sw x2, 60(x2)
    lw x3, 0(x4)
    sw x3, 40(x0)
    lw x5, 40(x0)

    