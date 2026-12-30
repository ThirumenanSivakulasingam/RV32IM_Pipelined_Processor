`timescale 1ns/1ps
// Self-checking testbench for target_adder, made by the RV32IM build board
module tb_target_adder;
  reg  [31:0] pc_ex;
  reg  [31:0] opA;
  reg  [31:0] imm;
  reg  jalr_sel;
  wire [31:0] br_target;
  wire [31:0] auipc_res;

  target_adder dut (
    .pc_ex(pc_ex),
    .opA(opA),
    .imm(imm),
    .jalr_sel(jalr_sel),
    .br_target(br_target),
    .auipc_res(auipc_res)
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

  initial begin
    #1 pc_ex = 0; opA = 0; imm = 0; jalr_sel = 0; #1;   // start from known inputs
    pc_ex = 32'h1000; opA = 32'h5555; jalr_sel = 0;
    imm = 32'h20; #5 eq(br_target, 32'h1020, "forward target"); imm = -32'h40; #5 eq(br_target, 32'h0FC0, "backward target");
    imm = 32'hABCDE000; #5 eq(auipc_res, 32'hABCDF000, "auipc_res");
    jalr_sel = 1; opA = 32'h2004; imm = 8; #5 eq(br_target, 32'h200C, "JALR target"); opA = 32'h2005; imm = 8; #5 eq(br_target, 32'h200C, "JALR target with bit 0 set"); opA = 32'h2004; imm = -4; #5 eq(br_target, 32'h2000, "JALR with a negative offset");
    verdict("BR-02"); $finish;
  end
endmodule
