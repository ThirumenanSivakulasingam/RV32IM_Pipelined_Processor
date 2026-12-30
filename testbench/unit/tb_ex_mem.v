`timescale 1ns/1ps
// Self-checking testbench for ex_mem, made by the RV32IM build board
module tb_ex_mem;
  reg  clk = 0;
  reg  rst_n;
  reg  exmem_en;
  reg  exmem_flush;
  reg  valid_ex;
  reg  [31:0] ex_result;
  reg  [31:0] store_data;
  reg  [4:0] rd_ex;
  reg  [31:0] pc_plus4_ex;
  reg  mem_read_ex;
  reg  mem_write_ex;
  reg  [1:0] mem_size_ex;
  reg  mem_unsigned_ex;
  reg  reg_write_ex;
  reg  [1:0] wb_sel_ex;
  reg  [2:0] event_ex;
  wire valid_mem;
  wire [31:0] ex_result_mem;
  wire [31:0] store_data_mem;
  wire [4:0] rd_mem;
  wire [31:0] pc_plus4_mem;
  wire mem_read_mem;
  wire mem_write_mem;
  wire [1:0] mem_size_mem;
  wire mem_unsigned_mem;
  wire reg_write_mem;
  wire [1:0] wb_sel_mem;
  wire [31:0] fwd_mem_data;
  wire [2:0] event_mem;

  ex_mem dut (
    .clk(clk),
    .rst_n(rst_n),
    .exmem_en(exmem_en),
    .exmem_flush(exmem_flush),
    .valid_ex(valid_ex),
    .ex_result(ex_result),
    .store_data(store_data),
    .rd_ex(rd_ex),
    .pc_plus4_ex(pc_plus4_ex),
    .mem_read_ex(mem_read_ex),
    .mem_write_ex(mem_write_ex),
    .mem_size_ex(mem_size_ex),
    .mem_unsigned_ex(mem_unsigned_ex),
    .reg_write_ex(reg_write_ex),
    .wb_sel_ex(wb_sel_ex),
    .event_ex(event_ex),
    .valid_mem(valid_mem),
    .ex_result_mem(ex_result_mem),
    .store_data_mem(store_data_mem),
    .rd_mem(rd_mem),
    .pc_plus4_mem(pc_plus4_mem),
    .mem_read_mem(mem_read_mem),
    .mem_write_mem(mem_write_mem),
    .mem_size_mem(mem_size_mem),
    .mem_unsigned_mem(mem_unsigned_mem),
    .reg_write_mem(reg_write_mem),
    .wb_sel_mem(wb_sel_mem),
    .fwd_mem_data(fwd_mem_data),
    .event_mem(event_mem)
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
      valid_ex = 1;
      ex_result = v(k, 0);
      store_data = v(k, 1);
      rd_ex = v(k, 2);
      pc_plus4_ex = v(k, 3);
      mem_read_ex = v(k, 4);
      mem_write_ex = v(k, 5);
      mem_size_ex = v(k, 6);
      mem_unsigned_ex = v(k, 7);
      reg_write_ex = v(k, 8);
      wb_sel_ex = v(k, 9);
      event_ex = v(k, 10);
    end
  endtask
  reg [31:0] e;
  task look(input integer k, input string when_);
    begin
      settle; eq(valid_mem, 1, $sformatf("valid_mem %s", when_));
      e = v(k, 0); eq(ex_result_mem, e[$bits(ex_result_mem)-1:0], $sformatf("ex_result_mem %s", when_));
      e = v(k, 1); eq(store_data_mem, e[$bits(store_data_mem)-1:0], $sformatf("store_data_mem %s", when_));
      e = v(k, 2); eq(rd_mem, e[$bits(rd_mem)-1:0], $sformatf("rd_mem %s", when_));
      e = v(k, 3); eq(pc_plus4_mem, e[$bits(pc_plus4_mem)-1:0], $sformatf("pc_plus4_mem %s", when_));
      e = v(k, 4); eq(mem_read_mem, e[$bits(mem_read_mem)-1:0], $sformatf("mem_read_mem %s", when_));
      e = v(k, 5); eq(mem_write_mem, e[$bits(mem_write_mem)-1:0], $sformatf("mem_write_mem %s", when_));
      e = v(k, 6); eq(mem_size_mem, e[$bits(mem_size_mem)-1:0], $sformatf("mem_size_mem %s", when_));
      e = v(k, 7); eq(mem_unsigned_mem, e[$bits(mem_unsigned_mem)-1:0], $sformatf("mem_unsigned_mem %s", when_));
      e = v(k, 8); eq(reg_write_mem, e[$bits(reg_write_mem)-1:0], $sformatf("reg_write_mem %s", when_));
      e = v(k, 9); eq(wb_sel_mem, e[$bits(wb_sel_mem)-1:0], $sformatf("wb_sel_mem %s", when_));
      e = v(k, 10); eq(event_mem, e[$bits(event_mem)-1:0], $sformatf("event_mem %s", when_));
      eq(fwd_mem_data, wb_sel_mem == 2 ? pc_plus4_mem : ex_result_mem, $sformatf("fwd_mem_data %s", when_));
    end
  endtask
  integer n;
  initial begin
    #1 rst_n = 0; exmem_en = 0; exmem_flush = 0; valid_ex = 0; ex_result = 0; store_data = 0; rd_ex = 0; pc_plus4_ex = 0; mem_read_ex = 0; mem_write_ex = 0; mem_size_ex = 0; mem_unsigned_ex = 0; reg_write_ex = 0; wb_sel_ex = 0; event_ex = 0; #1;   // start from known inputs
    exmem_en = 1; exmem_flush = 0; valid_ex = 1; do_reset;
    rst_n = 0; tick; settle; eq(valid_mem, 0, "valid_mem during reset"); tick; rst_n = 1;
    drive(1); tick;
    for (n = 2; n < 14; n = n + 1) begin drive(n); look(n - 1, "after capture"); tick; end
    exmem_en = 0; drive(20); look(13, "while held"); tick; look(13, "after one held cycle"); tick; look(13, "after two held cycles");
    exmem_en = 1; tick; look(20, "after the hold ends"); tick;
    exmem_flush = 1; drive(21); tick; settle; eq(valid_mem, 0, "valid_mem after a flush"); exmem_flush = 0;
    drive(22); tick; look(22, "after the bubble"); tick;
    valid_ex = 0; tick; settle; eq(valid_mem, 0, "valid_mem for an invalid instruction");
    verdict("PIPE-01c"); $finish;
  end
endmodule
