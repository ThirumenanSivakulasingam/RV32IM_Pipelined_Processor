"""Two-pass RV32IM assembler.

Usage:
    python assembler.py program.s program.hex
    python assembler.py --selftest

Output: one 32-bit hex word per line, starting at address 0 (for instruction_memory.v).

Example program.s:
        addi x1, x0, 5
        addi x2, x0, 0
    loop:
        add  x2, x2, x1
        addi x1, x1, -1
        bne  x1, x0, loop
        sw   x2, 0(x0)
    end:
        jal  x0, end

All 48 RV32IM instructions, plus: nop, mv, j, ret, and .word
Comments start with # or //.
"""
import re
import sys

# name: (funct7, funct3)
R_TYPE = {
    "add": (0x00, 0), "sub": (0x20, 0), "sll": (0x00, 1), "slt": (0x00, 2), "sltu": (0x00, 3),
    "xor": (0x00, 4), "srl": (0x00, 5), "sra": (0x20, 5), "or": (0x00, 6), "and": (0x00, 7),
    "mul": (0x01, 0), "mulh": (0x01, 1), "mulhsu": (0x01, 2), "mulhu": (0x01, 3),
    "div": (0x01, 4), "divu": (0x01, 5), "rem": (0x01, 6), "remu": (0x01, 7),
}
I_TYPE = {"addi": 0, "slti": 2, "sltiu": 3, "xori": 4, "ori": 6, "andi": 7}
SHIFTS = {"slli": (0x00, 1), "srli": (0x00, 5), "srai": (0x20, 5)}
LOADS = {"lb": 0, "lh": 1, "lw": 2, "lbu": 4, "lhu": 5}
STORES = {"sb": 0, "sh": 1, "sw": 2}
BRANCHES = {"beq": 0, "bne": 1, "blt": 4, "bge": 5, "bltu": 6, "bgeu": 7}
UPPER = {"lui": 0x37, "auipc": 0x17}
FIXED = {"ecall": 0x00000073, "ebreak": 0x00100073}

ABI = ["zero", "ra", "sp", "gp", "tp", "t0", "t1", "t2", "s0", "s1",
       "a0", "a1", "a2", "a3", "a4", "a5", "a6", "a7",
       "s2", "s3", "s4", "s5", "s6", "s7", "s8", "s9", "s10", "s11",
       "t3", "t4", "t5", "t6"]
REGS = {f"x{i}": i for i in range(32)}
REGS.update({name: i for i, name in enumerate(ABI)})
REGS["fp"] = 8


class AsmError(Exception):
    pass


def reg(text):
    if text.lower() not in REGS:
        raise AsmError(f"unknown register '{text}'")
    return REGS[text.lower()]


def number(text):
    try:
        return int(text, 0)
    except ValueError:
        raise AsmError(f"'{text}' is not a number") from None


def in_range(value, low, high, what):
    if not low <= value <= high:
        raise AsmError(f"{what} {value} is outside {low} to {high}")
    return value


def need(args, count, usage):
    if len(args) != count:
        raise AsmError(f"expected: {usage}")


def offset_to(text, pc, labels, limit):
    """Distance from pc to a label, or a plain number used as the distance."""
    value = labels[text] - pc if text in labels else None
    if value is None:
        if re.fullmatch(r"[A-Za-z_.$][\w.$]*", text):
            raise AsmError(f"unknown label '{text}'")
        value = number(text)
    in_range(value, -limit, limit - 2, "branch or jump distance")
    if value % 4:
        raise AsmError(f"target distance {value} is not a multiple of 4")
    return value


def enc_r(f7, rs2, rs1, f3, rd, op):
    return f7 << 25 | rs2 << 20 | rs1 << 15 | f3 << 12 | rd << 7 | op


def enc_i(imm, rs1, f3, rd, op):
    return (imm & 0xFFF) << 20 | rs1 << 15 | f3 << 12 | rd << 7 | op


def enc_s(imm, rs2, rs1, f3):
    return enc_r(imm >> 5 & 0x7F, rs2, rs1, f3, imm & 0x1F, 0x23)


def enc_b(imm, rs2, rs1, f3):
    top = (imm >> 12 & 1) << 6 | (imm >> 5 & 0x3F)
    low = (imm >> 1 & 0xF) << 1 | (imm >> 11 & 1)
    return enc_r(top, rs2, rs1, f3, low, 0x63)


def enc_j(imm, rd):
    bits = (imm >> 20 & 1) << 19 | (imm >> 1 & 0x3FF) << 9 | (imm >> 11 & 1) << 8 | (imm >> 12 & 0xFF)
    return bits << 12 | rd << 7 | 0x6F


def memory_operand(text):
    """'8(x2)' gives (8, 2)."""
    match = re.fullmatch(r"([^()]*)\(\s*(\w+)\s*\)", text)
    if not match:
        raise AsmError(f"expected offset(register), got '{text}'")
    offset = number(match.group(1).strip() or "0")
    return in_range(offset, -2048, 2047, "offset"), reg(match.group(2))


def fence_set(text):
    if not text or any(c not in "iorw" for c in text):
        raise AsmError(f"'{text}' must use the letters i, o, r, w")
    return sum(8 >> "iorw".index(c) for c in set(text))


def encode(name, args, pc, labels):
    # pseudo-instructions
    if name == "nop":
        need(args, 0, "nop")
        return enc_i(0, 0, 0, 0, 0x13)
    if name == "mv":
        need(args, 2, "mv rd, rs1")
        return enc_i(0, reg(args[1]), 0, reg(args[0]), 0x13)
    if name == "j":
        need(args, 1, "j label")
        return enc_j(offset_to(args[0], pc, labels, 1 << 20), 0)
    if name == "ret":
        need(args, 0, "ret")
        return enc_i(0, 1, 0, 0, 0x67)
    if name == ".word":
        need(args, 1, ".word value")
        return in_range(number(args[0]), -(1 << 31), (1 << 32) - 1, "word") & 0xFFFFFFFF

    if name in R_TYPE:
        need(args, 3, f"{name} rd, rs1, rs2")
        f7, f3 = R_TYPE[name]
        return enc_r(f7, reg(args[2]), reg(args[1]), f3, reg(args[0]), 0x33)
    if name in I_TYPE:
        need(args, 3, f"{name} rd, rs1, imm")
        imm = in_range(number(args[2]), -2048, 2047, "immediate")
        return enc_i(imm, reg(args[1]), I_TYPE[name], reg(args[0]), 0x13)
    if name in SHIFTS:
        need(args, 3, f"{name} rd, rs1, shamt")
        f7, f3 = SHIFTS[name]
        return enc_r(f7, in_range(number(args[2]), 0, 31, "shift amount"), reg(args[1]), f3, reg(args[0]), 0x13)
    if name in LOADS:
        need(args, 2, f"{name} rd, offset(rs1)")
        offset, base = memory_operand(args[1])
        return enc_i(offset, base, LOADS[name], reg(args[0]), 0x03)
    if name in STORES:
        need(args, 2, f"{name} rs2, offset(rs1)")
        offset, base = memory_operand(args[1])
        return enc_s(offset, reg(args[0]), base, STORES[name])
    if name in BRANCHES:
        need(args, 3, f"{name} rs1, rs2, label")
        return enc_b(offset_to(args[2], pc, labels, 1 << 12), reg(args[1]), reg(args[0]), BRANCHES[name])
    if name == "jal":
        if len(args) == 1:                       # jal label  means  jal ra, label
            args = ["ra"] + args
        need(args, 2, "jal rd, label")
        return enc_j(offset_to(args[1], pc, labels, 1 << 20), reg(args[0]))
    if name == "jalr":
        need(args, 2, "jalr rd, offset(rs1)")
        offset, base = memory_operand(args[1])
        return enc_i(offset, base, 0, reg(args[0]), 0x67)
    if name in UPPER:
        need(args, 2, f"{name} rd, imm20")
        return in_range(number(args[1]), 0, 0xFFFFF, "upper immediate") << 12 | reg(args[0]) << 7 | UPPER[name]
    if name == "fence":
        if not args:
            args = ["iorw", "iorw"]
        need(args, 2, "fence pred, succ")
        return fence_set(args[0]) << 24 | fence_set(args[1]) << 20 | 0x0F
    if name in FIXED:
        need(args, 0, name)
        return FIXED[name]
    raise AsmError(f"unsupported instruction '{name}'")


def assemble(source):
    labels, items, pc = {}, [], 0

    # Pass 1: give every instruction an address and collect the labels
    for line_no, line in enumerate(source.splitlines(), 1):
        text = re.split(r"#|//", line)[0].strip()
        while True:
            match = re.match(r"([A-Za-z_.$][\w.$]*)\s*:\s*", text)
            if not match:
                break
            if match.group(1) in labels:
                raise AsmError(f"line {line_no}: label '{match.group(1)}' is defined twice")
            labels[match.group(1)] = pc
            text = text[match.end():]
        if not text or text.split()[0] in (".text", ".globl", ".global"):
            continue
        parts = text.split(None, 1)
        args = [a.strip() for a in parts[1].split(",")] if len(parts) > 1 else []
        items.append((line_no, pc, parts[0].lower(), args))
        pc += 4

    # Pass 2: encode, now that every label is known
    words = []
    for line_no, address, name, args in items:
        try:
            words.append(encode(name, args, address, labels))
        except AsmError as error:
            raise AsmError(f"line {line_no}: {error}") from None
    return words


def selftest():
    golden = [
        ("addi x1, x0, 5", 0x00500093), ("add x3, x1, x2", 0x002081B3), ("sub x3, x1, x2", 0x402081B3),
        ("mul x3, x1, x2", 0x022081B3), ("srai x5, x6, 3", 0x40335293), ("lw x5, 8(x2)", 0x00812283),
        ("sw x5, 12(x2)", 0x00512623), ("lui x5, 0x12345", 0x123452B7), ("jalr x0, 0(x1)", 0x00008067),
        ("beq x1, x2, 8", 0x00208463), ("bne x1, x0, -4", 0xFE009EE3), ("jal x1, 8", 0x008000EF),
        ("fence", 0x0FF0000F), ("ecall", 0x00000073), ("ebreak", 0x00100073), ("nop", 0x00000013),
    ]
    ok = True
    for text, want in golden:
        got = assemble(text)[0]
        if got != want:
            ok = False
            print(f"   {text}: got {got:08x}, expected {want:08x}")

    # labels: forward by 8, then backward by 4
    if assemble("beq x1, x2, skip\nback: nop\nskip: bne x1, x0, back") != [0x00208463, 0x00000013, 0xFE009EE3]:
        ok = False
        print("   forward or backward label is wrong")

    for text in ("addi x1, x0, 2048", "slli x1, x1, 32", "add x1, x2, x32", "beq x1, x2, nowhere",
                 "beq x1, x2, 6", "csrrw x1, x2, x3", "lw x1, x2", "a: nop\na: nop"):
        try:
            assemble(text)
        except AsmError:
            continue
        ok = False
        print(f"   accepted invalid input: {text!r}")

    print("SYS-05 PASS" if ok else "SYS-05 FAIL")
    return ok


def main():
    if sys.argv[1:] == ["--selftest"]:
        sys.exit(0 if selftest() else 1)
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    try:
        with open(sys.argv[1], encoding="utf-8") as handle:
            words = assemble(handle.read())
    except (AsmError, OSError) as error:
        sys.exit(f"error: {error}")
    with open(sys.argv[2], "w", encoding="utf-8") as handle:
        handle.writelines(f"{word:08x}\n" for word in words)
    print(f"{len(words)} words written to {sys.argv[2]}")


if __name__ == "__main__":
    main()
