`timescale 1ns/1ps
// Self-checking testbench for program_counter, made by the RV32IM build board
module tb_program_counter;
  reg  clk = 0;
  reg  rst_n;
  reg  pc_en;
  reg  pc_src;
  reg  [31:0] br_target;
  wire [31:0] pc;
  wire [31:0] pc_plus4;

  program_counter dut (
    .clk(clk),
    .rst_n(rst_n),
    .pc_en(pc_en),
    .pc_src(pc_src),
    .br_target(br_target),
    .pc(pc),
    .pc_plus4(pc_plus4)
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

  reg [31:0] p0;
  initial begin
    #1 rst_n = 0; pc_en = 0; pc_src = 0; br_target = 0; #1;   // start from known inputs
    pc_en = 0; do_reset; settle; p0 = pc; eq(^p0 === 1'bx, 0, "pc unknown after reset"); eq(p0[1:0], 0, "pc alignment after reset"); eq(pc_plus4, p0 + 4, "pc_plus4 after reset"); tick;
    settle; eq(pc, p0, "pc while held after reset"); tick; pc_en = 1; tick; settle; eq(pc, p0 + 4, "pc after one step"); tick; settle; eq(pc, p0 + 8, "pc after two steps"); eq(pc_plus4, p0 + 12, "pc_plus4 after two steps");
    pc_en = 0; tick; tick; settle; eq(pc, p0 + 8, "pc while pc_en = 0"); tick;
    verdict("PC-01");
    pc_en = 1; pc_src = 1; br_target = 32'h00000420; tick; pc_src = 0; br_target = 32'h0BAD0000; settle; eq(pc, 32'h420, "pc after a redirect"); tick; settle; eq(pc, 32'h424, "pc one step after the redirect");
    tick; pc_src = 1; br_target = 32'h00000100; tick; pc_src = 0; settle; eq(pc, 32'h100, "pc after a backward redirect");
    verdict("PC-02"); $finish;
  end
endmodule
