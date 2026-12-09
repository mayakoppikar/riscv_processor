    .text
    .globl _start

_start:
    addi x10, x0, 64        # Array base at 0x40
    addi x2, x0, 3
    sw   x2, 0(x10)
    addi x2, x0, 7
    sw   x2, 4(x10)
    addi x2, x0, 1
    sw   x2, 8(x10)
    addi x2, x0, 5
    sw   x2, 12(x10)
    addi x4, x0, 0         # Accumulator

    addi x30, x0, 1        # Start marker
    addi x1, x10, 0        # Array pointer
    addi x3, x0, 4         # Elements remaining

loop:
    lw   x5, 0(x1)
    add  x4, x4, x5        # Immediate consumer, one stall per iteration
    addi x1, x1, 4
    addi x3, x3, -1
    bne  x3, x0, loop

    sw   x4, 16(x10)       # Expected word 16 at 0x50
    addi x31, x4, 0        # End marker carries the sum

    addi x0, x0, 0         # Keep the parking jump outside the measurement
    addi x0, x0, 0
done:
    jal  x0, done
