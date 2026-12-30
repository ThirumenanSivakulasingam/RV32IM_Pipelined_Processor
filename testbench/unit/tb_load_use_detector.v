`timescale 1ns/1ps
// Self-checking testbench for load_use_detector, made by the RV32IM build board
module tb_load_use_detector;
  reg  valid_id;
  reg  [4:0] rs1;
  reg  [4:0] rs2;
  reg  uses_rs1;
  reg  uses_rs2;
  reg  valid_ex;
  reg  mem_read_ex;
  reg  [4:0] rd_ex;
  wire load_use_stall;

  load_use_detector dut (
    .valid_id(valid_id),
    .rs1(rs1),
    .rs2(rs2),
    .uses_rs1(uses_rs1),
    .uses_rs2(uses_rs2),
    .valid_ex(valid_ex),
    .mem_read_ex(mem_read_ex),
    .rd_ex(rd_ex),
    .load_use_stall(load_use_stall)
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

  task s(input vi, input ve, input ld, input [4:0] d, input ua, input ub, input [4:0] a, input [4:0] b, input e, input string what);
    begin valid_id = vi; valid_ex = ve; mem_read_ex = ld; rd_ex = d; uses_rs1 = ua; uses_rs2 = ub; rs1 = a; rs2 = b; #5 eq(load_use_stall, e, $sformatf("load_use_stall: %s", what)); end
  endtask
  initial begin
    #1 valid_id = 0; rs1 = 0; rs2 = 0; uses_rs1 = 0; uses_rs2 = 0; valid_ex = 0; mem_read_ex = 0; rd_ex = 0; #1;   // start from known inputs
    s(1,1,1,5, 1,1,5,6, 1, "rs1 matches"); s(1,1,1,5, 1,1,6,5, 1, "rs2 matches"); s(1,1,1,5, 1,1,5,5, 1, "both match"); s(1,1,1,5, 1,1,6,7, 0, "no match");
    s(1,1,0,5, 1,1,5,5, 0, "EX is not a load"); s(1,0,1,5, 1,1,5,5, 0, "bubble in EX"); s(0,1,1,5, 1,1,5,5, 0, "bubble in ID");
    verdict("LU-01");
    s(1,1,1,0, 1,1,0,0, 0, "load to x0"); s(1,1,1,5, 0,1,5,6, 0, "rs1 not used"); s(1,1,1,5, 1,0,6,5, 0, "rs2 bits belong to an immediate");
    verdict("LU-02"); $finish;
  end
endmodule
