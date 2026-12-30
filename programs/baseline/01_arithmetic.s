# 01_arithmetic.s - Part 3 style: NOPs keep dependent instructions apart

        addi x1, x0, 10
        addi x2, x0, 3
        nop
        nop
        nop
        add  x3, x1, x2
        sub  x4, x1, x2
        and  x5, x1, x2
        or   x6, x1, x2
        xor  x7, x1, x2
        slt  x8, x2, x1
        sll  x9, x2, x2
end:    jal  x0, end

# expect x3 = 13
# expect x4 = 7
# expect x5 = 2
# expect x6 = 11
# expect x7 = 9
# expect x8 = 1
# expect x9 = 24
