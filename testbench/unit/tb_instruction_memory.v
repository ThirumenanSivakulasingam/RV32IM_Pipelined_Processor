`timescale 1ns/1ps
// Self-checking testbench for instruction_memory, made by the RV32IM build board
module tb_instruction_memory;
  reg  clk = 0;
  reg  rst_n;
  reg  imem_req;
  reg  [31:0] imem_addr;
  wire [127:0] imem_rdata;
  wire imem_ready;

  instruction_memory dut (
    .clk(clk),
    .rst_n(rst_n),
    .imem_req(imem_req),
    .imem_addr(imem_addr),
    .imem_rdata(imem_rdata),
    .imem_ready(imem_ready)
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

  // program.hex holds one 32-bit word per line: word n is 13000000 + n
  function [31:0] w(input integer n); w = 32'h13000000 + n; endfunction
  integer n, readies = 0; always @(posedge clk) if (imem_ready === 1) readies = readies + 1;
  task go(input [31:0] a);
    begin
      imem_req = 1; imem_addr = a; n = 0; settle;
      while (imem_ready !== 1 && n < 2000) begin tick; n = n + 1; settle; end
      if (n >= 2000) eq(0, 1, "imem_ready within 2000 cycles");
      eq(imem_rdata, {w(a/4+3), w(a/4+2), w(a/4+1), w(a/4)}, $sformatf("line at 0x%0h", a)); tick;
    end
  endtask
  initial begin
    #1 rst_n = 0; imem_req = 0; imem_addr = 0; #1;   // start from known inputs
    do_reset; go(0); imem_req = 0; tick; go(32'h10); imem_req = 0; tick; go(32'hF0); imem_req = 0; repeat (5) tick;
    verdict("IM-01");
    $display("@note A line takes %0d wait cycles.", n);
    readies = 0; go(32'h20); go(32'h30); imem_req = 0; repeat (40) tick; eq(readies, 2, "imem_ready cycles for two back-to-back requests");
    verdict("IM-02"); $finish;
  end
endmodule
