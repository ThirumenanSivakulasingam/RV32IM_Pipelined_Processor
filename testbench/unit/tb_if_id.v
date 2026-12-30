`timescale 1ns/1ps
// Self-checking testbench for if_id, made by the RV32IM build board
module tb_if_id;
  reg  clk = 0;
  reg  rst_n;
  reg  ifid_en;
  reg  ifid_flush;
  reg  valid_if;
  reg  [31:0] pc;
  reg  [31:0] pc_plus4;
  reg  [31:0] instr;
  wire valid_id;
  wire [31:0] pc_id;
  wire [31:0] pc_plus4_id;
  wire [31:0] instr_id;

  if_id dut (
    .clk(clk),
    .rst_n(rst_n),
    .ifid_en(ifid_en),
    .ifid_flush(ifid_flush),
    .valid_if(valid_if),
    .pc(pc),
    .pc_plus4(pc_plus4),
    .instr(instr),
    .valid_id(valid_id),
    .pc_id(pc_id),
    .pc_plus4_id(pc_plus4_id),
    .instr_id(instr_id)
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

  function [31:0] v(input integer k, input integer s); begin v = k * 32'h9E3779B1 + s * 32'h7F4A7C15; v = v ^ (v >> 13); end endfunction   // test pattern
  task drive(input integer k);
    begin
      valid_if = 1;
      pc = v(k, 0);
      pc_plus4 = v(k, 1);
      instr = v(k, 2);
    end
  endtask
  reg [31:0] e;
  task look(input integer k, input string when_);
    begin
      settle; eq(valid_id, 1, $sformatf("valid_id %s", when_));
      e = v(k, 0); eq(pc_id, e[$bits(pc_id)-1:0], $sformatf("pc_id %s", when_));
      e = v(k, 1); eq(pc_plus4_id, e[$bits(pc_plus4_id)-1:0], $sformatf("pc_plus4_id %s", when_));
      e = v(k, 2); eq(instr_id, e[$bits(instr_id)-1:0], $sformatf("instr_id %s", when_));
    end
  endtask
  integer n;
  initial begin
    #1 rst_n = 0; ifid_en = 0; ifid_flush = 0; valid_if = 0; pc = 0; pc_plus4 = 0; instr = 0; #1;   // start from known inputs
    ifid_en = 1; ifid_flush = 0; valid_if = 1; do_reset;
    rst_n = 0; tick; settle; eq(valid_id, 0, "valid_id during reset"); tick; rst_n = 1;
    drive(1); tick;
    for (n = 2; n < 14; n = n + 1) begin drive(n); look(n - 1, "after capture"); tick; end
    ifid_en = 0; drive(20); look(13, "while held"); tick; look(13, "after one held cycle"); tick; look(13, "after two held cycles");
    ifid_en = 1; tick; look(20, "after the hold ends"); tick;
    ifid_flush = 1; drive(21); tick; settle; eq(valid_id, 0, "valid_id after a flush"); ifid_flush = 0;
    drive(22); tick; look(22, "after the bubble"); tick;
    valid_if = 0; tick; settle; eq(valid_id, 0, "valid_id for an invalid instruction");
    verdict("PIPE-01a"); $finish;
  end
endmodule
