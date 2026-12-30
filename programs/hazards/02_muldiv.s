# 02_muldiv.s - M extension, with results used straight away

        addi x1, x0, -20
        addi x2, x0, 6
        mul  x3, x1, x2
        div  x4, x1, x2
        rem  x5, x1, x2
        mul  x6, x4, x2         # quotient * divisor
        add  x7, x6, x5         # + remainder gives back the dividend
        div  x8, x1, x0         # divide by zero gives -1
end:    jal  x0, end

# expect x3 = -120
# expect x4 = -3
# expect x5 = -2
# expect x7 = -20
# expect x8 = -1
