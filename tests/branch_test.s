    .text
    .globl _start

_start:
    addi x1, x0, 64 # x1 = 64
    addi x2, x0, 41 # x2 = 41   
    addi x2, x0, 42 # x2 = 42
    sw   x2, 0(x1)
    addi x3, x0, 5 # x3 = 5
    addi x4, x0, 5 # x4 = 5
    beq  x3, x4, taken
    addi x31, x0, 99     # Wrong-path register write
    sw   x0, 0(x1)       # Wrong-path store
taken:
    addi x5, x0, 7 # x5 =  7
    bne  x3, x4, fail 
    lw   x6, 0(x1)
    addi x7, x0, 1      # Completion marker

done:
    beq  x0, x0, done

fail:
    addi x7, x0, -1
    beq  x0, x0, done
