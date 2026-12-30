// alu.v - integer ALU, combinational
// The alu_op codes must be the same as in control_unit.v.

module alu (
    input  wire [31:0] opA,
    input  wire [31:0] alu_b,
    input  wire [3:0]  alu_op,
    output reg  [31:0] alu_res
);

    localparam ALU_ADD = 4'd0, ALU_SUB = 4'd1, ALU_AND  = 4'd2, ALU_OR   = 4'd3,
               ALU_XOR = 4'd4, ALU_SLL = 4'd5, ALU_SRL  = 4'd6, ALU_SRA  = 4'd7,
               ALU_SLT = 4'd8, ALU_SLTU = 4'd9, ALU_COPY_B = 4'd10;

    wire [4:0] shamt = alu_b[4:0];        // RV32 shifts use five bits only

    always @(*) begin
        case (alu_op)
            ALU_ADD:    alu_res = opA + alu_b;
            ALU_SUB:    alu_res = opA - alu_b;
            ALU_AND:    alu_res = opA & alu_b;
            ALU_OR:     alu_res = opA | alu_b;
            ALU_XOR:    alu_res = opA ^ alu_b;
            ALU_SLL:    alu_res = opA << shamt;
            ALU_SRL:    alu_res = opA >> shamt;
            ALU_SRA:    alu_res = $signed(opA) >>> shamt;
            ALU_SLT:    alu_res = ($signed(opA) < $signed(alu_b)) ? 32'd1 : 32'd0;
            ALU_SLTU:   alu_res = (opA < alu_b) ? 32'd1 : 32'd0;
            ALU_COPY_B: alu_res = alu_b;   // LUI
            default:    alu_res = 32'd0;
        endcase
    end

endmodule
