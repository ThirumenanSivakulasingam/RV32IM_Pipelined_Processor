`timescale 1ns/1ps
// Self-checking testbench for branch_unit, made by the RV32IM build board
module tb_branch_unit;
  reg  valid_ex;
  reg  [31:0] opA;
  reg  [31:0] opB;
  reg  [2:0] br_type;
  reg  is_branch;
  reg  is_jal;
  reg  is_jalr;
  reg  [31:0] br_target;
  wire cmp_true;
  wire pc_src;
  wire target_misaligned;

  branch_unit dut (
    .valid_ex(valid_ex),
    .opA(opA),
    .opB(opB),
    .br_type(br_type),
    .is_branch(is_branch),
    .is_jal(is_jal),
    .is_jalr(is_jalr),
    .cmp_true(cmp_true),
    .pc_src(pc_src)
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

  task b(input [2:0] f, input [31:0] x, input [31:0] y, input e, input string name);
    begin
      valid_ex = 1; is_branch = 1; br_type = f; opA = x; opB = y; #5 eq(pc_src, e, $sformatf("pc_src for %s %h %h", name, x, y)); eq(cmp_true, e, $sformatf("cmp_true for %s %h %h", name, x, y));
      valid_ex = 0; #5 eq(pc_src, 0, "pc_src for a bubble"); valid_ex = 1; is_branch = 0; #5 eq(pc_src, 0, "pc_src when the instruction is not a branch");
    end
  endtask
  initial begin
    #1 valid_ex = 0; opA = 0; opB = 0; br_type = 0; is_branch = 0; is_jal = 0; is_jalr = 0; br_target = 0; #1;   // start from known inputs
    b(0, 5, 5, 1, "BEQ"); b(0, 5, 6, 0, "BEQ"); b(1, 5, 6, 1, "BNE"); b(1, 5, 5, 0, "BNE");
    b(4, -1, 1, 1, "BLT"); b(4, 1, -1, 0, "BLT"); b(4, 3, 3, 0, "BLT"); b(5, 1, -1, 1, "BGE"); b(5, -1, 1, 0, "BGE"); b(5, 3, 3, 1, "BGE");
    b(6, 1, -1, 1, "BLTU"); b(6, -1, 1, 0, "BLTU"); b(6, 3, 3, 0, "BLTU"); b(7, -1, 1, 1, "BGEU"); b(7, 1, -1, 0, "BGEU"); b(7, 3, 3, 1, "BGEU");
    is_jal = 1; #5 eq(pc_src, 1, "pc_src for JAL"); valid_ex = 0; #5 eq(pc_src, 0, "pc_src for a JAL bubble"); valid_ex = 1; is_jal = 0; is_jalr = 1; #5 eq(pc_src, 1, "pc_src for JALR");
    verdict("BR-01"); $finish;
  end
endmodule
