// decode_stage.v - ID: instruction fields, control unit and immediate generator
// The register file sits beside this module, in rv32im_core.

module decode_stage (
    input  wire [31:0] instr_id,
    output wire [4:0]  rs1,
    output wire [4:0]  rs2,
    output wire [4:0]  rd,
    output wire [31:0] imm,
    output wire [3:0]  alu_op,
    output wire        alu_src_b,
    output wire [1:0]  res_sel,
    output wire [1:0]  mul_op,
    output wire [1:0]  div_op,
    output wire [2:0]  br_type,
    output wire        is_branch,
    output wire        is_jal,
    output wire        is_jalr,
    output wire        mem_read,
    output wire        mem_write,
    output wire [1:0]  mem_size,
    output wire        mem_unsigned,
    output wire        reg_write,
    output wire [1:0]  wb_sel,
    output wire        uses_rs1,
    output wire        uses_rs2,
    output wire [2:0]  event_id
);

    assign rd  = instr_id[11:7];
    assign rs1 = instr_id[19:15];
    assign rs2 = instr_id[24:20];

    control_unit u_control (
        .opcode(instr_id[6:0]), .funct3(instr_id[14:12]), .funct7(instr_id[31:25]), .rs2(instr_id[24:20]),
        .alu_op(alu_op), .alu_src_b(alu_src_b), .res_sel(res_sel), .mul_op(mul_op), .div_op(div_op),
        .br_type(br_type), .is_branch(is_branch), .is_jal(is_jal), .is_jalr(is_jalr),
        .mem_read(mem_read), .mem_write(mem_write), .mem_size(mem_size), .mem_unsigned(mem_unsigned),
        .reg_write(reg_write), .wb_sel(wb_sel), .uses_rs1(uses_rs1), .uses_rs2(uses_rs2),
        .event_id(event_id)
    );

    immediate_gen u_imm (.instr(instr_id), .imm(imm));

endmodule
