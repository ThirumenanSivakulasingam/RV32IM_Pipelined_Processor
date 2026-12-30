# demo.s - a short program that shows every hazard once. Best first waveform.

        addi x1, x0, 5
        addi x2, x1, 3          # needs x1 at once: forwarded from MEM
        add  x3, x1, x2         # x1 from WB, x2 from MEM
        sw   x3, 0(x0)          # store data forwarded, then a D-cache miss

        lw   x4, 0(x0)
        add  x5, x4, x1         # load-use: one stall
        beq  x5, x5, skip       # taken: two younger instructions are flushed
        addi x6, x0, 99         # must never happen
        addi x7, x0, 99         # must never happen
skip:   mul  x8, x2, x1         # EX waits for the multiplier
end:    jal  x0, end

# expect x1 = 5
# expect x2 = 8
# expect x3 = 13
# expect x4 = 13
# expect x5 = 18
# expect x6 = 0
# expect x7 = 0
# expect x8 = 40
