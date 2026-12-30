// target_adder.v - branch and jump target, and the AUIPC result

module target_adder (
    input  wire [31:0] pc_ex,
    input  wire [31:0] opA,           // rs1 after forwarding, for JALR
    input  wire [31:0] imm,
    input  wire        jalr_sel,      // 1 = JALR
    output wire [31:0] br_target,
    output wire [31:0] auipc_res
);

    wire [31:0] base = jalr_sel ? opA : pc_ex;
    wire [31:0] sum  = base + imm;

    assign auipc_res = sum;
    assign br_target = jalr_sel ? {sum[31:1], 1'b0} : sum;   // JALR clears bit 0

endmodule
