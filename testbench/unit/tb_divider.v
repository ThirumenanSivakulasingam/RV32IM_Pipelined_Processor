`timescale 1ns/1ps
// Self-checking testbench for divider, made by the RV32IM build board
module tb_divider;
  reg  clk = 0;
  reg  rst_n;
  reg  div_start;
  reg  [1:0] div_op;
  reg  [31:0] opA;
  reg  [31:0] opB;
  wire [31:0] div_res;
  wire div_busy;
  wire div_done;

  divider dut (
    .clk(clk),
    .rst_n(rst_n),
    .div_start(div_start),
    .div_op(div_op),
    .opA(opA),
    .opB(opB),
    .div_res(div_res),
    .div_busy(div_busy),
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

  integer n, i; reg [31:0] a, b;
  // one start pulse; the operands change afterwards, because forwarded values can disappear while EX waits
  task go(input [1:0] op, input [31:0] x, input [31:0] y, input [31:0] e, input string name);
    begin
      div_op = op; opA = x; opB = y; div_start = 1; n = 0; settle;
      while (div_done !== 1 && n < 200) begin tick; div_start = 0; opA = 32'hBAD0BAD0; opB = 32'h0BAD0BAD; n = n + 1; settle; end
      if (n >= 200) eq(0, 1, $sformatf("div_done within 200 cycles for %s", name));
      eq(div_res, e, $sformatf("%s of %h and %h", name, x, y));
      tick; div_start = 0; opA = x; opB = y; tick; tick; settle; eq(div_res, e, $sformatf("%s result two cycles after done", name)); tick;
    end
  endtask
  initial begin
    #1 rst_n = 0; div_start = 0; div_op = 0; opA = 0; opB = 0; #1;   // start from known inputs
    do_reset;
    go(0, 20, 6, 3, "DIV"); go(0, -20, 6, -3, "DIV"); go(0, 20, -6, -3, "DIV"); go(0, -20, -6, 3, "DIV"); go(2, 20, 6, 2, "REM"); go(2, -20, 6, -2, "REM"); go(2, 20, -6, 2, "REM"); go(2, -20, -6, -2, "REM"); go(0, 32'h80000000, 1, 32'h80000000, "DIV");
    for (i = 0; i < 8; i = i + 1) begin a = $random; b = $random >>> (i * 3); if (b == 0) b = 3; go(0, a, b, $signed(a) / $signed(b), "DIV"); go(2, a, b, $signed(a) % $signed(b), "REM"); end
    verdict("M-04"); $display("@note The divider answers after %0d wait cycles.", n);
    go(1, 32'hFFFFFFFF, 2, 32'h7FFFFFFF, "DIVU"); go(3, 32'hFFFFFFFF, 16, 15, "REMU"); go(1, 5, 32'hFFFFFFFE, 0, "DIVU"); go(3, 5, 32'hFFFFFFFE, 5, "REMU");
    for (i = 0; i < 8; i = i + 1) begin a = $random; b = $random; b = b >> (i * 3); if (b == 0) b = 3; go(1, a, b, a / b, "DIVU"); go(3, a, b, a % b, "REMU"); end
    verdict("M-05");
    go(0, 77, 0, 32'hFFFFFFFF, "DIV"); go(0, -77, 0, 32'hFFFFFFFF, "DIV"); go(1, 77, 0, 32'hFFFFFFFF, "DIVU"); go(2, 77, 0, 77, "REM"); go(2, -77, 0, -77, "REM"); go(3, 77, 0, 77, "REMU");
    verdict("M-06");
    go(0, 32'h80000000, 32'hFFFFFFFF, 32'h80000000, "DIV"); go(2, 32'h80000000, 32'hFFFFFFFF, 0, "REM"); go(1, 32'h80000000, 32'hFFFFFFFF, 0, "DIVU"); go(3, 32'h80000000, 32'hFFFFFFFF, 32'h80000000, "REMU");
    verdict("M-07"); $finish;
  end
endmodule
