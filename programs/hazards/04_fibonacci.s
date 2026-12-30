# 04_fibonacci.s - writes 12 Fibonacci numbers to memory, then adds them up

        addi x1, x0, 0x100      # array
        addi x2, x0, 12         # length
        addi x3, x0, 0
        addi x4, x0, 1
fill:   sw   x3, 0(x1)
        add  x5, x3, x4
        mv   x3, x4
        mv   x4, x5
        addi x1, x1, 4
        addi x2, x2, -1
        bne  x2, x0, fill

        addi x1, x0, 0x100
        addi x2, x0, 12
        addi x10, x0, 0
sum:    lw   x6, 0(x1)
        add  x10, x10, x6       # load-use every time
        addi x1, x1, 4
        addi x2, x2, -1
        bne  x2, x0, sum
end:    jal  x0, end

# expect x6 = 89
# expect x10 = 232
