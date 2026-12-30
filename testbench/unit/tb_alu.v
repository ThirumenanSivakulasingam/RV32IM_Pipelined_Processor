`timescale 1ns/1ps
// Self-checking testbench for alu, made by the RV32IM build board
module tb_alu;
  reg  [31:0] opA;
  reg  [31:0] alu_b;
  reg  [3:0] alu_op;
  wire [31:0] alu_res;

  alu dut (
    .opA(opA),
    .alu_b(alu_b),
    .alu_op(alu_op),
    .alu_res(alu_res)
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

  integer i; reg [31:0] a, b;
  task op(input [3:0] k, input [31:0] x, input [31:0] y, input [31:0] e, input string name);
    begin alu_op = k; opA = x; alu_b = y; #5 eq(alu_res, e, $sformatf("%s of %h and %h", name, x, y)); end
  endtask
  localparam [3:0] ADD_ = 0, SUB_ = 1, AND_ = 2, OR_ = 3, XOR_ = 4, SLL_ = 5, SRL_ = 6, SRA_ = 7, SLT_ = 8, SLTU_ = 9, COPY_B_ = 10;   // the alu_op codes
  initial begin
    #1 opA = 0; alu_b = 0; alu_op = 0; #1;   // start from known inputs
    op(ADD_, 32'hFFFFFFFF, 1, 0, "ADD"); op(ADD_, 32'h7FFFFFFF, 1, 32'h80000000, "ADD"); op(SUB_, 0, 1, 32'hFFFFFFFF, "SUB"); op(SUB_, 32'h80000000, 1, 32'h7FFFFFFF, "SUB");
    for (i = 0; i < 50; i = i + 1) begin a = $random; b = $random; op(ADD_, a, b, a + b, "ADD"); op(SUB_, a, b, a - b, "SUB"); end
    verdict("ALU-01");
    for (i = 0; i < 50; i = i + 1) begin a = $random; b = $random; op(AND_, a, b, a & b, "AND"); op(OR_, a, b, a | b, "OR"); op(XOR_, a, b, a ^ b, "XOR"); end
    verdict("ALU-02");
    op(SLL_, 1, 32'h00000021, 2, "SLL"); op(SRL_, 32'h80000000, 32'hFFFFFFE4, 32'h08000000, "SRL"); op(SRA_, 32'h80000000, 32'h00000024, 32'hF8000000, "SRA");
    for (i = 0; i < 32; i = i + 1) begin a = $random; op(SLL_, a, i, a << i, "SLL"); end
    verdict("ALU-03");
    for (i = 0; i < 32; i = i + 1) begin op(SRL_, 32'h90000001, i, 32'h90000001 >> i, "SRL"); op(SRA_, 32'h90000001, i, $signed(32'h90000001) >>> i, "SRA"); op(SRA_, 32'h70000001, i, 32'h70000001 >> i, "SRA"); end
    verdict("ALU-04");
    op(SLT_, 32'hFFFFFFFF, 1, 1, "SLT"); op(SLTU_, 32'hFFFFFFFF, 1, 0, "SLTU"); op(SLT_, 1, 32'hFFFFFFFF, 0, "SLT"); op(SLTU_, 1, 32'hFFFFFFFF, 1, "SLTU"); op(SLT_, 32'h80000000, 32'h7FFFFFFF, 1, "SLT"); op(SLTU_, 32'h80000000, 32'h7FFFFFFF, 0, "SLTU"); op(SLT_, 5, 5, 0, "SLT"); op(SLTU_, 5, 5, 0, "SLTU");
    verdict("ALU-05");
    op(ADD_, 10, 32'hFFFFFFFD, 7, "ADD"); op(COPY_B_, 32'hDEADBEEF, 32'h12345000, 32'h12345000, "COPY_B"); op(COPY_B_, 0, 32'hFFFFF000, 32'hFFFFF000, "COPY_B");
    verdict("ALU-06"); $finish;
  end
endmodule
