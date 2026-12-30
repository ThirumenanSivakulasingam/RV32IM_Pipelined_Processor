`timescale 1ns/1ps
// Self-checking testbench for retire_monitor, made by the RV32IM build board
module tb_retire_monitor;
  reg  clk = 0;
  reg  rst_n;
  reg  valid_wb;
  reg  memwb_en;
  reg  [4:0] rd_wb;
  reg  reg_write_wb;
  reg  [31:0] wb_data;
  reg  [31:0] pc_plus4_wb;
  reg  [2:0] event_wb;
  wire retire_valid;
  wire [31:0] retire_pc;
  wire [31:0] retire_count;
  wire halted;

  retire_monitor dut (
    .clk(clk),
    .rst_n(rst_n),
    .valid_wb(valid_wb),
    .memwb_en(memwb_en),
    .rd_wb(rd_wb),
    .reg_write_wb(reg_write_wb),
    .wb_data(wb_data),
    .pc_plus4_wb(pc_plus4_wb),
    .event_wb(event_wb),
    .retire_valid(retire_valid),
    .retire_pc(retire_pc),
    .retire_count(retire_count),
    .halted(halted)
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

  integer n = 0; reg [31:0] seen [0:15];
  always @(posedge clk) if (rst_n && retire_valid === 1) begin seen[n] = retire_pc; n = n + 1; end
  task ins(input v, input e, input [31:0] pc); begin valid_wb = v; memwb_en = e; pc_plus4_wb = pc + 4; rd_wb = 3; reg_write_wb = v; wb_data = pc; tick; end endtask
  initial begin
    #1 rst_n = 0; valid_wb = 0; memwb_en = 0; rd_wb = 0; reg_write_wb = 0; wb_data = 0; pc_plus4_wb = 0; event_wb = 0; #1;   // start from known inputs
    memwb_en = 1; do_reset; n = 0;
    ins(1, 1, 32'h00); ins(1, 1, 32'h04); ins(0, 1, 32'h08);           // two instructions and a bubble
    ins(1, 0, 32'h0C); ins(1, 0, 32'h0C); ins(1, 1, 32'h0C);           // one instruction held for two cycles
    ins(1, 1, 32'h40); ins(0, 1, 0); ins(0, 1, 0); settle;
    eq(n, 4, "retire_valid cycles"); eq(retire_count, 4, "retire_count");
    if (n == 4) begin eq(seen[0], 32'h00, "first retire_pc"); eq(seen[1], 32'h04, "second retire_pc"); eq(seen[2], 32'h0C, "third retire_pc"); eq(seen[3], 32'h40, "fourth retire_pc"); end
    eq(halted, 0, "halted with no event");
    verdict("RT-01"); $finish;
  end
endmodule
