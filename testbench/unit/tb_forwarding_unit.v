`timescale 1ns/1ps
// Self-checking testbench for forwarding_unit, made by the RV32IM build board
module tb_forwarding_unit;
  reg  [4:0] rs1_ex;
  reg  [4:0] rs2_ex;
  reg  uses_rs1_ex;
  reg  uses_rs2_ex;
  reg  valid_mem;
  reg  [4:0] rd_mem;
  reg  reg_write_mem;
  reg  mem_read_mem;
  reg  [4:0] rd_wb;
  reg  reg_write_wb;
  wire [1:0] fwdA_sel;
  wire [1:0] fwdB_sel;

  forwarding_unit dut (
    .rs1_ex(rs1_ex),
    .rs2_ex(rs2_ex),
    .uses_rs1_ex(uses_rs1_ex),
    .uses_rs2_ex(uses_rs2_ex),
    .valid_mem(valid_mem),
    .rd_mem(rd_mem),
    .reg_write_mem(reg_write_mem),
    .mem_read_mem(mem_read_mem),
    .rd_wb(rd_wb),
    .reg_write_wb(reg_write_wb),
    .fwdA_sel(fwdA_sel),
    .fwdB_sel(fwdB_sel)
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

  task s(input vm, input wm, input lm, input [4:0] dm, input ww, input [4:0] dw, input ua, input ub, input [4:0] a, input [4:0] b, input [1:0] ea, input [1:0] eb, input string what);
    begin
      valid_mem = vm; reg_write_mem = wm; mem_read_mem = lm; rd_mem = dm; reg_write_wb = ww; rd_wb = dw; uses_rs1_ex = ua; uses_rs2_ex = ub; rs1_ex = a; rs2_ex = b; #5;
      eq(fwdA_sel, ea, $sformatf("fwdA_sel: %s", what)); eq(fwdB_sel, eb, $sformatf("fwdB_sel: %s", what));
    end
  endtask
  initial begin
    #1 rs1_ex = 0; rs2_ex = 0; uses_rs1_ex = 0; uses_rs2_ex = 0; valid_mem = 0; rd_mem = 0; reg_write_mem = 0; mem_read_mem = 0; rd_wb = 0; reg_write_wb = 0; #1;   // start from known inputs
    s(1,1,0,5, 1,6, 1,1,5,6, 1,2, "rs1 from MEM, rs2 from WB"); s(1,1,0,5, 1,6, 1,1,6,5, 2,1, "rs1 from WB, rs2 from MEM"); s(1,1,0,5, 1,6, 1,1,7,8, 0,0, "no match");
    s(1,0,0,5, 0,6, 1,1,5,6, 0,0, "producers that write nothing"); s(0,1,0,5, 1,6, 1,1,5,5, 0,0, "bubble in MEM"); s(1,1,0,21, 1,5, 1,1,5,5, 2,2, "indices that differ in one bit");
    verdict("FWD-01");
    s(1,1,0,9, 1,9, 1,1,9,9, 1,1, "both producers write x9"); s(0,1,0,9, 1,9, 1,1,9,9, 2,2, "both match but MEM is a bubble");
    verdict("FWD-02");
    s(1,1,0,0, 1,0, 1,1,0,0, 0,0, "x0"); s(1,1,0,5, 1,6, 0,1,5,5, 0,1, "rs1 not used"); s(1,1,0,5, 1,6, 1,0,6,6, 2,0, "rs2 not used");
    verdict("FWD-03");
    s(1,1,1,5, 0,0, 1,1,5,5, 0,0, "load in MEM");
    verdict("FWD-04"); $finish;
  end
endmodule
