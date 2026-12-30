`timescale 1ns/1ps
// Self-checking testbench for data_memory, made by the RV32IM build board
module tb_data_memory;
  reg  clk = 0;
  reg  ram_en;
  reg  ram_we;
  reg  [31:0] ram_addr;
  reg  [127:0] ram_wdata;
  wire [127:0] ram_rdata;

  data_memory dut (
    .clk(clk),
    .ram_en(ram_en),
    .ram_we(ram_we),
    .ram_addr(ram_addr),
    .ram_wdata(ram_wdata),
    .ram_rdata(ram_rdata)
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

  localparam [127:0] L1 = 128'h33333333_22222222_11111111_00000001, L2 = 128'hDDDDDDDD_CCCCCCCC_BBBBBBBB_AAAAAAAA;
  task wr(input [31:0] a, input [127:0] v); begin ram_en = 1; ram_we = 1; ram_addr = a; ram_wdata = v; tick; ram_en = 0; ram_we = 0; end endtask
  task rd(input [31:0] a, input [127:0] v, input string what);
    begin ram_en = 1; ram_we = 0; ram_addr = a; tick; tick; settle; eq(ram_rdata, v, what); tick; ram_en = 0; end
  endtask
  initial begin
    #1 ram_en = 0; ram_we = 0; ram_addr = 0; ram_wdata = 0; #1;   // start from known inputs
    tick; wr(32'h100, L1); rd(32'h100, L1, "line at 0x100");
    ram_en = 0; ram_we = 1; ram_addr = 32'h100; ram_wdata = L2; tick; ram_we = 0; rd(32'h100, L1, "line at 0x100 after a write with ram_en = 0");
    verdict("BM-01");
    wr(32'h110, L2); wr(32'h120, ~L1);
    rd(32'h100, L1, "line at 0x100 after writing its neighbour"); rd(32'h110, L2, "line at 0x110"); rd(32'h120, ~L1, "line at 0x120");
    verdict("BM-02"); $finish;
  end
endmodule
