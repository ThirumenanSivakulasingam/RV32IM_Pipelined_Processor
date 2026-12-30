`timescale 1ns/1ps
// Self-checking testbench for mem_wb, made by the RV32IM build board
module tb_mem_wb;
  reg  clk = 0;
  reg  rst_n;
  reg  memwb_en;
  reg  memwb_flush;
  reg  valid_mem;
  reg  [31:0] load_data;
  reg  [31:0] ex_result_mem;
  reg  [31:0] pc_plus4_mem;
  reg  [4:0] rd_mem;
  reg  reg_write_mem;
  reg  [1:0] wb_sel_mem;
  reg  [2:0] event_mem;
  wire valid_wb;
  wire [31:0] load_data_wb;
  wire [31:0] ex_result_wb;
  wire [31:0] pc_plus4_wb;
  wire [4:0] rd_wb;
  wire reg_write_memwb;
  wire [1:0] wb_sel_wb;
  wire [2:0] event_wb;

  mem_wb dut (
    .clk(clk),
    .rst_n(rst_n),
    .memwb_en(memwb_en),
    .memwb_flush(memwb_flush),
    .valid_mem(valid_mem),
    .load_data(load_data),
    .ex_result_mem(ex_result_mem),
    .pc_plus4_mem(pc_plus4_mem),
    .rd_mem(rd_mem),
    .reg_write_mem(reg_write_mem),
    .wb_sel_mem(wb_sel_mem),
    .event_mem(event_mem),
    .valid_wb(valid_wb),
    .load_data_wb(load_data_wb),
    .ex_result_wb(ex_result_wb),
    .pc_plus4_wb(pc_plus4_wb),
    .rd_wb(rd_wb),
    .reg_write_memwb(reg_write_memwb),
    .wb_sel_wb(wb_sel_wb),
    .event_wb(event_wb)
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
      valid_mem = 1;
      load_data = v(k, 0);
      ex_result_mem = v(k, 1);
      pc_plus4_mem = v(k, 2);
      rd_mem = v(k, 3);
      reg_write_mem = v(k, 4);
      wb_sel_mem = v(k, 5);
      event_mem = v(k, 6);
    end
  endtask
  reg [31:0] e;
  task look(input integer k, input string when_);
    begin
      settle; eq(valid_wb, 1, $sformatf("valid_wb %s", when_));
      e = v(k, 0); eq(load_data_wb, e[$bits(load_data_wb)-1:0], $sformatf("load_data_wb %s", when_));
      e = v(k, 1); eq(ex_result_wb, e[$bits(ex_result_wb)-1:0], $sformatf("ex_result_wb %s", when_));
      e = v(k, 2); eq(pc_plus4_wb, e[$bits(pc_plus4_wb)-1:0], $sformatf("pc_plus4_wb %s", when_));
      e = v(k, 3); eq(rd_wb, e[$bits(rd_wb)-1:0], $sformatf("rd_wb %s", when_));
      e = v(k, 4); eq(reg_write_memwb, e[$bits(reg_write_memwb)-1:0], $sformatf("reg_write_memwb %s", when_));
      e = v(k, 5); eq(wb_sel_wb, e[$bits(wb_sel_wb)-1:0], $sformatf("wb_sel_wb %s", when_));
      e = v(k, 6); eq(event_wb, e[$bits(event_wb)-1:0], $sformatf("event_wb %s", when_));
    end
  endtask
  integer n;
  initial begin
    #1 rst_n = 0; memwb_en = 0; memwb_flush = 0; valid_mem = 0; load_data = 0; ex_result_mem = 0; pc_plus4_mem = 0; rd_mem = 0; reg_write_mem = 0; wb_sel_mem = 0; event_mem = 0; #1;   // start from known inputs
    memwb_en = 1; memwb_flush = 0; valid_mem = 1; do_reset;
    rst_n = 0; tick; settle; eq(valid_wb, 0, "valid_wb during reset"); tick; rst_n = 1;
    drive(1); tick;
    for (n = 2; n < 14; n = n + 1) begin drive(n); look(n - 1, "after capture"); tick; end
    memwb_en = 0; drive(20); look(13, "while held"); tick; look(13, "after one held cycle"); tick; look(13, "after two held cycles");
    memwb_en = 1; tick; look(20, "after the hold ends"); tick;
    memwb_flush = 1; drive(21); tick; settle; eq(valid_wb, 0, "valid_wb after a flush"); memwb_flush = 0;
    drive(22); tick; look(22, "after the bubble"); tick;
    valid_mem = 0; tick; settle; eq(valid_wb, 0, "valid_wb for an invalid instruction");
    verdict("PIPE-01d"); $finish;
  end
endmodule
