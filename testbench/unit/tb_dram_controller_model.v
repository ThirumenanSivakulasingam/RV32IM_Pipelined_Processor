`timescale 1ns/1ps
// Self-checking testbench for dram_controller_model, made by the RV32IM build board
module tb_dram_controller_model;
  reg  clk = 0;
  reg  rst_n;
  reg  dmem_req;
  reg  dmem_we;
  reg  [31:0] dmem_addr;
  reg  [127:0] dmem_wdata;
  reg  [127:0] ram_rdata;
  wire [127:0] dmem_rdata;
  wire dmem_ready;
  wire ram_en;
  wire ram_we;
  wire [31:0] ram_addr;
  wire [127:0] ram_wdata;

  dram_controller_model dut (
    .clk(clk),
    .rst_n(rst_n),
    .dmem_req(dmem_req),
    .dmem_we(dmem_we),
    .dmem_addr(dmem_addr),
    .dmem_wdata(dmem_wdata),
    .ram_rdata(ram_rdata),
    .dmem_rdata(dmem_rdata),
    .dmem_ready(dmem_ready),
    .ram_en(ram_en),
    .ram_we(ram_we),
    .ram_addr(ram_addr),
    .ram_wdata(ram_wdata)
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

  // RAM stand-in: works for controllers that expect either same-cycle or next-cycle read data
  reg [127:0] ram [0:255]; reg [127:0] last; integer i, n, readies = 0;
  always @(posedge clk) begin
    if (ram_en === 1 && ram_we === 1) ram[ram_addr[11:4]] = ram_wdata;
    if (ram_en === 1 && ram_we === 0) last = ram[ram_addr[11:4]];
    if (dmem_ready === 1) readies = readies + 1;
  end
  always @* ram_rdata = (ram_en === 1 && ram_we === 0) ? ram[ram_addr[11:4]] : last;
  // one request, held until dmem_ready; n = cycles waited
  task go(input we, input [31:0] a, input [127:0] d);
    begin
      dmem_req = 1; dmem_we = we; dmem_addr = a; dmem_wdata = d; n = 0; settle;
      while (dmem_ready !== 1 && n < 2000) begin tick; n = n + 1; settle; end
      if (n >= 2000) eq(0, 1, "dmem_ready within 2000 cycles");
      if (!we) eq(dmem_rdata, d, $sformatf("dmem_rdata for 0x%0h", a));
      tick;
    end
  endtask
  initial begin
    #1 rst_n = 0; dmem_req = 0; dmem_we = 0; dmem_addr = 0; dmem_wdata = 0; ram_rdata = 0; #1;   // start from known inputs
    for (i = 0; i < 256; i = i + 1) ram[i] = {4{32'hC0DE0000 + i}};
    last = 0; do_reset; go(0, 32'h200, {4{32'hC0DE0020}}); dmem_req = 0; eq(n >= 1, 1, "read takes at least one wait cycle"); $display("@note The controller answers a read after %0d wait cycles.", n);
    go(1, 32'h210, 128'h4_00000003_00000002_00000001); dmem_req = 0; dmem_we = 0; eq(n >= 1, 1, "write takes at least one wait cycle");
    repeat (3) tick; eq(ram[8'h21], 128'h4_00000003_00000002_00000001, "RAM line at 0x210 after the write"); eq(ram[8'h20], {4{32'hC0DE0020}}, "RAM line at 0x200 left alone");
    verdict("BM-03");
    readies = 0; go(1, 32'h300, 128'h55); go(0, 32'h210, 128'h4_00000003_00000002_00000001); dmem_req = 0;   // back to back: write-back, then refill
    repeat (60) tick; eq(readies, 2, "dmem_ready cycles for two requests"); eq(ram[8'h30], 128'h55, "RAM line at 0x300");
    verdict("BM-04");
    dmem_req = 1; dmem_we = 0; dmem_addr = 32'h200; tick; tick; dmem_req = 0; do_reset; readies = 0;
    repeat (60) tick; eq(readies, 0, "dmem_ready cycles after a reset"); go(0, 32'h230, {4{32'hC0DE0023}}); dmem_req = 0;
    verdict("BM-05"); $finish;
  end
endmodule
