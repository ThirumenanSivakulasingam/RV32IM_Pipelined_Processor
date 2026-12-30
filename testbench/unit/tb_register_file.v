`timescale 1ns/1ps
// Self-checking testbench for register_file, made by the RV32IM build board
module tb_register_file;
  reg  clk = 0;
  reg  rst_n;
  reg  [4:0] rs1;
  reg  [4:0] rs2;
  reg  [4:0] rd_wb;
  reg  [31:0] wb_data;
  reg  reg_write_wb;
  wire [31:0] rs1_data;
  wire [31:0] rs2_data;

  register_file dut (
    .clk(clk),
    .rst_n(rst_n),
    .rs1(rs1),
    .rs2(rs2),
    .rd_wb(rd_wb),
    .wb_data(wb_data),
    .reg_write_wb(reg_write_wb),
    .rs1_data(rs1_data),
    .rs2_data(rs2_data)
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

  integer i;
  task wr(input [4:0] r, input [31:0] v);
    begin rd_wb = r; wb_data = v; reg_write_wb = 1; tick; reg_write_wb = 0; end
  endtask
  initial begin
    #1 rst_n = 0; rs1 = 0; rs2 = 0; rd_wb = 0; wb_data = 0; reg_write_wb = 0; #1;   // start from known inputs
    do_reset;
    // RF-01: fill x1..x31, then read two different registers at once
    for (i = 1; i < 32; i = i + 1) wr(i, 32'hA5000000 + i * 32'h00010101);
    for (i = 1; i < 32; i = i + 1) begin
      rs1 = i; rs2 = 32 - i; settle;
      eq(rs1_data, 32'hA5000000 + i * 32'h00010101, $sformatf("rs1_data for x%0d", i));
      eq(rs2_data, 32'hA5000000 + (32 - i) * 32'h00010101, $sformatf("rs2_data for x%0d", 32 - i));
      tick;
    end
    verdict("RF-01");
    // RF-02: x0 stays 0, during the write and after it
    rs1 = 0; rs2 = 0; rd_wb = 0; wb_data = 32'hDEADBEEF; reg_write_wb = 1; settle;
    eq(rs1_data, 0, "x0 on rs1 while x0 is written"); eq(rs2_data, 0, "x0 on rs2 while x0 is written");
    tick; reg_write_wb = 0; settle;
    eq(rs1_data, 0, "x0 on rs1 after the write"); eq(rs2_data, 0, "x0 on rs2 after the write"); tick;
    verdict("RF-02");
    // RF-03: enable low means no write
    wr(5, 32'h11112222); rd_wb = 5; wb_data = 32'hFFFFFFFF; reg_write_wb = 0; rs1 = 5; tick; tick; settle;
    eq(rs1_data, 32'h11112222, "x5 with reg_write_wb = 0"); tick;
    verdict("RF-03");
    // RF-04: ID reads the register that WB is writing in the same cycle
    wr(7, 32'h01010101); wr(8, 32'h08080808);
    rs1 = 7; rs2 = 8; rd_wb = 7; wb_data = 32'h70707070; reg_write_wb = 1; settle;
    eq(rs1_data, 32'h70707070, "rs1 read in the cycle x7 is written"); eq(rs2_data, 32'h08080808, "rs2 (x8) while x7 is written"); tick;
    rd_wb = 8; wb_data = 32'h80808080; settle;
    eq(rs2_data, 32'h80808080, "rs2 read in the cycle x8 is written"); tick; reg_write_wb = 0;
    verdict("RF-04"); $finish;
  end
endmodule
