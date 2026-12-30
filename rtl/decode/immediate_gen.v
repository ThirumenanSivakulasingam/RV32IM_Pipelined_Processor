// immediate_gen.v - builds the 32-bit immediate for each format

module immediate_gen (
    input  wire [31:0] instr,
    output reg  [31:0] imm
);

    wire [6:0] opcode = instr[6:0];
    wire       sign   = instr[31];

    always @(*) begin
        case (opcode)
            // S: stores
            7'b0100011: imm = {{20{sign}}, instr[31:25], instr[11:7]};
            // B: branches, bit 0 is always 0
            7'b1100011: imm = {{19{sign}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
            // J: JAL, bit 0 is always 0
            7'b1101111: imm = {{11{sign}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
            // U: LUI and AUIPC, already in bits 31:12
            7'b0110111,
            7'b0010111: imm = {instr[31:12], 12'b0};
            // I: everything else (the ALU uses only bits 4:0 for shifts)
            default:    imm = {{20{sign}}, instr[31:20]};
        endcase
    end

endmodule
