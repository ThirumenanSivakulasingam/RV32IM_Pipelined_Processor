# 03_bytes.s - byte and halfword loads and stores, little-endian

        lui  x1, 0x80FF8
        addi x1, x1, -255       # x1 = 0x80FF7F01
        sw   x1, 16(x0)
        lb   x2, 19(x0)         # 0x80 sign-extended
        lbu  x3, 19(x0)
        lh   x4, 16(x0)
        addi x5, x0, 0xAB
        sb   x5, 17(x0)
        lw   x6, 16(x0)
end:    jal  x0, end

# expect x1 = 0x80FF7F01
# expect x2 = -128
# expect x3 = 0x80
# expect x4 = 0x7F01
# expect x6 = 0x80FFAB01
