// branch_unit.v - compares the operands and decides whether fetch is redirected

module branch_unit (
    input  wire        valid_ex,
    input  wire [31:0] opA,
    input  wire [31:0] opB,
    input  wire [2:0]  br_type,       // funct3 of the branch
    input  wire        is_branch,
    input  wire        is_jal,
    input  wire        is_jalr,
    output reg         cmp_true,
    output wire        pc_src
);

    always @(*) begin
        case (br_type)
            3'b000:  cmp_true = (opA == opB);                    // BEQ
            3'b001:  cmp_true = (opA != opB);                    // BNE
            3'b100:  cmp_true = ($signed(opA) <  $signed(opB));  // BLT
            3'b101:  cmp_true = ($signed(opA) >= $signed(opB));  // BGE
            3'b110:  cmp_true = (opA <  opB);                    // BLTU
            3'b111:  cmp_true = (opA >= opB);                    // BGEU
            default: cmp_true = 1'b0;
        endcase
    end

    // A bubble must never redirect
    assign pc_src = valid_ex && ((is_branch && cmp_true) || is_jal || is_jalr);

endmodule
