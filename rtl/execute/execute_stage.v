// execute_stage.v - EX: forwarding muxes, Src B mux, five units and the result mux

module execute_stage (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        valid_ex,
    input  wire [31:0] pc_ex,
    input  wire [31:0] rs1_data_ex,
    input  wire [31:0] rs2_data_ex,
    input  wire [31:0] imm_ex,
    input  wire [3:0]  alu_op_ex,
    input  wire        alu_src_b_ex,
    input  wire [1:0]  res_sel_ex,
    input  wire [1:0]  mul_op_ex,
    input  wire [1:0]  div_op_ex,
    input  wire [2:0]  br_type_ex,
    input  wire        is_branch_ex,
    input  wire        is_jal_ex,
    input  wire        is_jalr_ex,
    input  wire [1:0]  fwdA_sel,      // 00 ID/EX, 01 EX/MEM, 10 WB
    input  wire [1:0]  fwdB_sel,
    input  wire [31:0] fwd_mem_data,
    input  wire [31:0] wb_data,
    input  wire        mul_start,
    input  wire        div_start,
    output reg  [31:0] ex_result,
    output wire [31:0] store_data,
    output wire [31:0] br_target,
    output wire        pc_src,
    output wire        mul_done,
    output wire        div_done
);

    // ---------------- forwarding muxes ----------------
    reg [31:0] opA;
    reg [31:0] opB;

    always @(*) begin
        case (fwdA_sel)
            2'b01:   opA = fwd_mem_data;
            2'b10:   opA = wb_data;
            default: opA = rs1_data_ex;
        endcase
        case (fwdB_sel)
            2'b01:   opB = fwd_mem_data;
            2'b10:   opB = wb_data;
            default: opB = rs2_data_ex;
        endcase
    end

    // Store data is taken before the Src B mux, which selects the address offset
    assign store_data = opB;
    wire [31:0] alu_b = alu_src_b_ex ? imm_ex : opB;

    // ---------------- units ----------------
    wire [31:0] alu_res, mul_res, div_res, auipc_res;
    wire        mul_busy, div_busy, cmp_true;

    alu u_alu (.opA(opA), .alu_b(alu_b), .alu_op(alu_op_ex), .alu_res(alu_res));

    multiplier u_mul (
        .clk(clk), .rst_n(rst_n), .mul_start(mul_start), .mul_op(mul_op_ex),
        .opA(opA), .opB(opB), .mul_res(mul_res), .mul_busy(mul_busy), .mul_done(mul_done)
    );

    divider u_div (
        .clk(clk), .rst_n(rst_n), .div_start(div_start), .div_op(div_op_ex),
        .opA(opA), .opB(opB), .div_res(div_res), .div_busy(div_busy), .div_done(div_done)
    );

    target_adder u_target (
        .pc_ex(pc_ex), .opA(opA), .imm(imm_ex), .jalr_sel(is_jalr_ex),
        .br_target(br_target), .auipc_res(auipc_res)
    );

    branch_unit u_branch (
        .valid_ex(valid_ex), .opA(opA), .opB(opB), .br_type(br_type_ex),
        .is_branch(is_branch_ex), .is_jal(is_jal_ex), .is_jalr(is_jalr_ex),
        .cmp_true(cmp_true), .pc_src(pc_src)
    );

    // ---------------- result mux ----------------
    always @(*) begin
        case (res_sel_ex)
            2'b00:   ex_result = alu_res;
            2'b01:   ex_result = mul_res;
            2'b10:   ex_result = div_res;
            default: ex_result = auipc_res;
        endcase
    end

endmodule
