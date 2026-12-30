`timescale 1ns/1ps
// Self-checking testbench for decode_stage, made by the RV32IM build board
module tb_decode_stage;
  reg  [31:0] instr_id;
  wire [4:0] rs1;
  wire [4:0] rs2;
  wire [4:0] rd;
  wire [31:0] imm;
  wire [3:0] alu_op;
  wire alu_src_b;
  wire [1:0] res_sel;
  wire [1:0] mul_op;
  wire [1:0] div_op;
  wire [2:0] br_type;
  wire is_branch;
  wire is_jal;
  wire is_jalr;
  wire mem_read;
  wire mem_write;
  wire [1:0] mem_size;
  wire mem_unsigned;
  wire reg_write;
  wire [1:0] wb_sel;
  wire uses_rs1;
  wire uses_rs2;
  wire [2:0] event_id;

  decode_stage dut (
    .instr_id(instr_id),
    .rs1(rs1),
    .rs2(rs2),
    .rd(rd),
    .imm(imm),
    .alu_op(alu_op),
    .alu_src_b(alu_src_b),
    .res_sel(res_sel),
    .mul_op(mul_op),
    .div_op(div_op),
    .br_type(br_type),
    .is_branch(is_branch),
    .is_jal(is_jal),
    .is_jalr(is_jalr),
    .mem_read(mem_read),
    .mem_write(mem_write),
    .mem_size(mem_size),
    .mem_unsigned(mem_unsigned),
    .reg_write(reg_write),
    .wb_sel(wb_sel),
    .uses_rs1(uses_rs1),
    .uses_rs2(uses_rs2),
    .event_id(event_id)
  );

  integer bad = 0;
  // compare, and explain the first few differences
  task eq(input [127:0] got, input [127:0] exp, input string what);
    if (got !== exp) begin
      bad = bad + 1;
      if (bad <= 3) $display("@- %s: got %0h, expected %0h (time %0t)", what, got, exp, $time);
    end
  endtask
  task verdict(input string id);
    begin
      if (bad == 0) $display("@%s PASS", id); else $display("@%s FAIL", id);
      bad = 0;
    end
  endtask

  // compare one group of controls; x in the expected value means "don't care"
  task ck(input [26:0] e, input string name);
    begin
      if (^e[26 +: 1] !== 1'bx) eq(reg_write, e[26 +: 1], $sformatf("reg_write for %s", name));
      if (^e[25 +: 1] !== 1'bx) eq(alu_src_b, e[25 +: 1], $sformatf("alu_src_b for %s", name));
      if (^e[21 +: 4] !== 1'bx) eq(alu_op, e[21 +: 4], $sformatf("alu_op for %s", name));
      if (^e[19 +: 2] !== 1'bx) eq(res_sel, e[19 +: 2], $sformatf("res_sel for %s", name));
      if (^e[18 +: 1] !== 1'bx) eq(mem_read, e[18 +: 1], $sformatf("mem_read for %s", name));
      if (^e[17 +: 1] !== 1'bx) eq(mem_write, e[17 +: 1], $sformatf("mem_write for %s", name));
      if (^e[15 +: 2] !== 1'bx) eq(mem_size, e[15 +: 2], $sformatf("mem_size for %s", name));
      if (^e[14 +: 1] !== 1'bx) eq(mem_unsigned, e[14 +: 1], $sformatf("mem_unsigned for %s", name));
      if (^e[12 +: 2] !== 1'bx) eq(wb_sel, e[12 +: 2], $sformatf("wb_sel for %s", name));
      if (^e[11 +: 1] !== 1'bx) eq(is_branch, e[11 +: 1], $sformatf("is_branch for %s", name));
      if (^e[10 +: 1] !== 1'bx) eq(is_jal, e[10 +: 1], $sformatf("is_jal for %s", name));
      if (^e[9 +: 1] !== 1'bx) eq(is_jalr, e[9 +: 1], $sformatf("is_jalr for %s", name));
      if (^e[7 +: 2] !== 1'bx) eq(mul_op, e[7 +: 2], $sformatf("mul_op for %s", name));
      if (^e[5 +: 2] !== 1'bx) eq(div_op, e[5 +: 2], $sformatf("div_op for %s", name));
      if (^e[2 +: 3] !== 1'bx) eq(br_type, e[2 +: 3], $sformatf("br_type for %s", name));
      if (^e[1 +: 1] !== 1'bx) eq(uses_rs1, e[1 +: 1], $sformatf("uses_rs1 for %s", name));
      if (^e[0 +: 1] !== 1'bx) eq(uses_rs2, e[0 +: 1], $sformatf("uses_rs2 for %s", name));
    end
  endtask
  task f(input [31:0] i, input [31:0] im, input string name);
    begin instr_id = i; #5; eq(rs1, i[19:15], $sformatf("rs1 for %s", name)); eq(rs2, i[24:20], $sformatf("rs2 for %s", name)); eq(rd, i[11:7], $sformatf("rd for %s", name)); if (^im !== 1'bx) eq(imm, im, $sformatf("imm for %s", name)); end
  endtask
  initial begin
    #1 instr_id = 0; #1;   // start from known inputs
    f(32'h40988FB3, 32'bx, "SUB"); ck({1'd1,1'd0,4'd1,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SUB");
    f(32'hFF950A93, 32'hFFFFFFF9, "ADDI"); ck({1'd1,1'd1,4'd0,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "ADDI");
    f(32'h64ED183, 32'h64, "LHU"); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd1,1'd1,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LHU");
    f(32'hFD362E23, 32'hFFFFFFDC, "SW"); ck({1'd0,1'd1,4'd0,2'd0,1'd0,1'd1,2'd2,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SW");
    f(32'hFDB760E3, 32'hFFFFFFC0, "BLTU"); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd1,1'd0,1'd0,2'bxx,2'bxx,3'd6,1'd1,1'd1}, "BLTU");
    f(32'hAAAAAF37, 32'hAAAAA000, "LUI"); ck({1'd1,1'd1,4'd10,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd0,1'd0}, "LUI");
    f(32'h5597, 32'h5000, "AUIPC"); ck({1'd1,1'bx,4'bxxxx,2'd3,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd0,1'd0}, "AUIPC");
    f(32'h3000EF, 32'h802, "JAL"); ck({1'd1,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'd2,1'd0,1'd1,1'd0,2'bxx,2'bxx,3'bxxx,1'd0,1'd0}, "JAL");
    f(32'hC280E7, 32'hC, "JALR"); ck({1'd1,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'd2,1'd0,1'd0,1'd1,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "JALR");
    f(32'h2A4F433, 32'bx, "REMU"); ck({1'd1,1'bx,4'bxxxx,2'd2,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'd3,3'bxxx,1'd1,1'd1}, "REMU");
    verdict("ID-01"); $finish;
  end
endmodule
