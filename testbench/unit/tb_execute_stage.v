`timescale 1ns/1ps
// Self-checking testbench for execute_stage, made by the RV32IM build board
module tb_execute_stage;
  reg  clk = 0;
  reg  rst_n;
  reg  valid_ex;
  reg  [31:0] pc_ex;
  reg  [31:0] rs1_data_ex;
  reg  [31:0] rs2_data_ex;
  reg  [31:0] imm_ex;
  reg  [3:0] alu_op_ex;
  reg  alu_src_b_ex;
  reg  [1:0] res_sel_ex;
  reg  [1:0] mul_op_ex;
  reg  [1:0] div_op_ex;
  reg  [2:0] br_type_ex;
  reg  is_branch_ex;
  reg  is_jal_ex;
  reg  is_jalr_ex;
  reg  [1:0] fwdA_sel;
  reg  [1:0] fwdB_sel;
  reg  [31:0] fwd_mem_data;
  reg  [31:0] wb_data;
  reg  mul_start;
  reg  div_start;
  wire [31:0] ex_result;
  wire [31:0] store_data;
  wire [31:0] br_target;
  wire pc_src;
  wire mul_done;
  wire div_done;

  execute_stage dut (
    .clk(clk),
    .rst_n(rst_n),
    .valid_ex(valid_ex),
    .pc_ex(pc_ex),
    .rs1_data_ex(rs1_data_ex),
    .rs2_data_ex(rs2_data_ex),
    .imm_ex(imm_ex),
    .alu_op_ex(alu_op_ex),
    .alu_src_b_ex(alu_src_b_ex),
    .res_sel_ex(res_sel_ex),
    .mul_op_ex(mul_op_ex),
    .div_op_ex(div_op_ex),
    .br_type_ex(br_type_ex),
    .is_branch_ex(is_branch_ex),
    .is_jal_ex(is_jal_ex),
    .is_jalr_ex(is_jalr_ex),
    .fwdA_sel(fwdA_sel),
    .fwdB_sel(fwdB_sel),
    .fwd_mem_data(fwd_mem_data),
    .wb_data(wb_data),
    .mul_start(mul_start),
    .div_start(div_start),
    .ex_result(ex_result),
    .store_data(store_data),
    .br_target(br_target),
    .pc_src(pc_src),
    .mul_done(mul_done),
    .div_done(div_done)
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

  always #5 clk = ~clk;
  task tick; begin @(posedge clk); #1; end endtask   // inputs change just after the edge
  task settle; #7; endtask                           // outputs are read just before the next edge

  task do_reset; begin rst_n = 0; tick; tick; tick; rst_n = 1; tick; end endtask

  integer n;
  task md(input isdiv, input [31:0] e, input string name);
    begin
      res_sel_ex = isdiv ? 2 : 1; mul_start = !isdiv; div_start = isdiv; n = 0; settle;
      while ((isdiv ? div_done : mul_done) !== 1 && n < 200) begin tick; mul_start = 0; div_start = 0; n = n + 1; settle; end
      eq(n < 200, 1, $sformatf("%s finishes", name)); eq(ex_result, e, name); tick; mul_start = 0; div_start = 0; tick;
    end
  endtask
  initial begin
    #1 rst_n = 0; valid_ex = 0; pc_ex = 0; rs1_data_ex = 0; rs2_data_ex = 0; imm_ex = 0; alu_op_ex = 0; alu_src_b_ex = 0; res_sel_ex = 0; mul_op_ex = 0; div_op_ex = 0; br_type_ex = 0; is_branch_ex = 0; is_jal_ex = 0; is_jalr_ex = 0; fwdA_sel = 0; fwdB_sel = 0; fwd_mem_data = 0; wb_data = 0; mul_start = 0; div_start = 0; #1;   // start from known inputs
    valid_ex = 1; pc_ex = 32'h1000; rs1_data_ex = 100; rs2_data_ex = 7; imm_ex = 32'h30; fwd_mem_data = 32'h2222; wb_data = 32'h3333; do_reset;
    res_sel_ex = 0; alu_op_ex = 0; alu_src_b_ex = 0; settle; eq(ex_result, 107, "ADD rs1 + rs2"); alu_src_b_ex = 1; #1 eq(ex_result, 148, "ADD rs1 + imm"); tick;
    res_sel_ex = 3; settle; eq(ex_result, 32'h1030, "AUIPC result"); tick; alu_src_b_ex = 0;
    mul_op_ex = 0; md(0, 700, "MUL 100 * 7"); div_op_ex = 0; md(1, 14, "DIV 100 / 7"); div_op_ex = 2; md(1, 2, "REM 100 / 7");
    res_sel_ex = 0; fwdA_sel = 1; settle; eq(ex_result, 32'h2229, "opA from EX/MEM"); tick; fwdA_sel = 2; settle; eq(ex_result, 32'h333A, "opA from WB"); tick; fwdA_sel = 0;
    is_branch_ex = 1; br_type_ex = 0; settle; eq(pc_src, 0, "pc_src for BEQ 100, 7"); br_type_ex = 1; #1 eq(pc_src, 1, "pc_src for BNE 100, 7"); eq(br_target, 32'h1030, "branch target"); tick;
    is_branch_ex = 0; is_jalr_ex = 1; settle; eq(br_target, 32'h94, "JALR target"); eq(pc_src, 1, "pc_src for JALR"); tick; is_jalr_ex = 0;
    verdict("EX-01");
    alu_src_b_ex = 1; settle; eq(store_data, 7, "store_data from ID/EX"); eq(ex_result, 148, "store address"); tick; fwdB_sel = 1; settle; eq(store_data, 32'h2222, "store_data from EX/MEM"); eq(ex_result, 148, "store address with rs2 forwarded"); tick; fwdB_sel = 2; settle; eq(store_data, 32'h3333, "store_data from WB");
    verdict("EX-02"); $finish;
  end
endmodule
