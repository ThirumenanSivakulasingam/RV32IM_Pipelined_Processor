`timescale 1ns/1ps
// Self-checking testbench for multiplier, made by the RV32IM build board
module tb_multiplier;
  reg  clk = 0;
  reg  rst_n;
  reg  mul_start;
  reg  [1:0] mul_op;
  reg  [31:0] opA;
  reg  [31:0] opB;
  wire [31:0] mul_res;
  wire mul_busy;
  wire mul_done;

  multiplier dut (
    .clk(clk),
    .rst_n(rst_n),
    .mul_start(mul_start),
    .mul_op(mul_op),
    .opA(opA),
    .opB(opB),
    .mul_res(mul_res),
    .mul_busy(mul_busy),
    .mul_done(mul_done)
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

  integer n, i; reg [31:0] a, b;
  // one start pulse; the operands change afterwards, because forwarded values can disappear while EX waits
  task go(input [1:0] op, input [31:0] x, input [31:0] y, input [31:0] e, input string name);
    begin
      mul_op = op; opA = x; opB = y; mul_start = 1; n = 0; settle;
      while (mul_done !== 1 && n < 200) begin tick; mul_start = 0; opA = 32'hBAD0BAD0; opB = 32'h0BAD0BAD; n = n + 1; settle; end
      if (n >= 200) eq(0, 1, $sformatf("mul_done within 200 cycles for %s", name));
      eq(mul_res, e, $sformatf("%s of %h and %h", name, x, y));
      tick; mul_start = 0; opA = x; opB = y; tick; tick; settle; eq(mul_res, e, $sformatf("%s result two cycles after done", name)); tick;
    end
  endtask
  reg signed [65:0] w;
  task all(input [31:0] x, input [31:0] y, input integer from, input integer to);
    begin
      if (from <= 0) begin w = {34'b0, x} * {34'b0, y}; go(0, x, y, w[31:0], "MUL"); end
      if (from <= 1 && to >= 1) begin w = $signed(x) * $signed(y); go(1, x, y, w[63:32], "MULH"); end
      if (to >= 2) begin w = $signed(x) * $signed({1'b0, y}); go(2, x, y, w[63:32], "MULHSU"); w = {34'b0, x} * {34'b0, y}; go(3, x, y, w[63:32], "MULHU"); end
    end
  endtask
  initial begin
    #1 rst_n = 0; mul_start = 0; mul_op = 0; opA = 0; opB = 0; #1;   // start from known inputs
    do_reset;
    go(0, 7, 6, 42, "MUL"); go(0, 32'hFFFFFFFF, 5, 32'hFFFFFFFB, "MUL"); for (i = 0; i < 12; i = i + 1) begin a = $random; b = $random; all(a, b, 0, 0); end
    verdict("M-01"); $display("@note The multiplier answers after %0d wait cycles.", n);
    go(1, 32'h80000000, 32'h80000000, 32'h40000000, "MULH"); go(1, 32'hFFFFFFFF, 32'hFFFFFFFF, 0, "MULH"); go(1, 32'hFFFFFFFF, 1, 32'hFFFFFFFF, "MULH"); for (i = 0; i < 12; i = i + 1) begin a = $random; b = $random; all(a, b, 1, 1); end
    verdict("M-02");
    go(2, 32'hFFFFFFFF, 32'hFFFFFFFF, 32'hFFFFFFFF, "MULHSU"); go(3, 32'hFFFFFFFF, 32'hFFFFFFFF, 32'hFFFFFFFE, "MULHU"); go(2, 32'h80000000, 2, 32'hFFFFFFFF, "MULHSU"); for (i = 0; i < 12; i = i + 1) begin a = $random; b = $random; all(a, b, 2, 2); end
    verdict("M-03"); $finish;
  end
endmodule
