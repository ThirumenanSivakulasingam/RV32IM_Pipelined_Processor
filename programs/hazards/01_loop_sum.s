# 01_loop_sum.s - adds 1 to 10 in a loop, then doubles the result in a function

        addi x1, x0, 10         # counter
        addi x10, x0, 0         # sum
loop:   add  x10, x10, x1
        addi x1, x1, -1
        bne  x1, x0, loop
        jal  ra, double
        addi x11, x10, 1
end:    jal  x0, end

double: add  x10, x10, x10
        ret

# expect x10 = 110
# expect x11 = 111
