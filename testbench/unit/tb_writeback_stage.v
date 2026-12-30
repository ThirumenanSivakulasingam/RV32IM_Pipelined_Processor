`timescale 1ns/1ps
// Self-checking testbench for writeback_stage, made by the RV32IM build board
module tb_writeback_stage;
  reg  valid_wb;
  reg  reg_write_memwb;
  reg  [4:0] rd_wb;
  reg  [1:0] wb_sel_wb;
  reg  [31:0] ex_result_wb;
  reg  [31:0] load_data_wb;
  reg  [31:0] pc_plus4_wb;
  wire [31:0] wb_data;
  wire reg_write_wb;

  writeback_stage dut (
    .valid_wb(valid_wb),
    .reg_write_memwb(reg_write_memwb),
    .rd_wb(rd_wb),
    .wb_sel_wb(wb_sel_wb),
    .ex_result_wb(ex_result_wb),
    .load_data_wb(load_data_wb),
    .pc_plus4_wb(pc_plus4_wb),
    .wb_data(wb_data),
    .reg_write_wb(reg_write_wb)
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

  integer i;
  initial begin
    #1 valid_wb = 0; reg_write_memwb = 0; rd_wb = 0; wb_sel_wb = 0; ex_result_wb = 0; load_data_wb = 0; pc_plus4_wb = 0; #1;   // start from known inputs
    ex_result_wb = 32'hE0E0E0E0; load_data_wb = 32'h10AD10AD; pc_plus4_wb = 32'h00000104; valid_wb = 1; reg_write_memwb = 1; rd_wb = 9;
    wb_sel_wb = 0; #5 eq(wb_data, 32'hE0E0E0E0, "wb_data for wb_sel 00"); wb_sel_wb = 1; #5 eq(wb_data, 32'h10AD10AD, "wb_data for wb_sel 01"); wb_sel_wb = 2; #5 eq(wb_data, 32'h00000104, "wb_data for wb_sel 10");
    wb_sel_wb = 3; #5 eq(^wb_data === 1'bx, 0, "wb_data unknown for wb_sel 11"); wb_sel_wb = 0; #5 eq(reg_write_wb, 1, "reg_write_wb for a normal write");
    verdict("WB-01");
    valid_wb = 0; #5 eq(reg_write_wb, 0, "reg_write_wb for a bubble"); valid_wb = 1; reg_write_memwb = 0; #5 eq(reg_write_wb, 0, "reg_write_wb when nothing is written");
    verdict("WB-02");
    reg_write_memwb = 1; rd_wb = 0; #5 eq(reg_write_wb, 0, "reg_write_wb for x0");
    for (i = 1; i < 32; i = i + 1) begin rd_wb = i; #5 eq(reg_write_wb, 1, $sformatf("reg_write_wb for x%0d", i)); end
    verdict("WB-03"); $finish;
  end
endmodule
