`timescale 1ns/1ps
// Self-checking testbench for dcache, made by the RV32IM build board
module tb_dcache;
  reg  clk = 0;
  reg  rst_n;
  reg  [31:0] dc_addr;
  reg  [31:0] dc_wdata;
  reg  [3:0] dc_be;
  reg  dc_we;
  reg  dc_re;
  reg  dc_valid;
  reg  [127:0] dmem_rdata;
  reg  dmem_ready;
  wire [31:0] dc_rdata;
  wire dc_ready;
  wire dc_hit;
  wire dcache_miss;
  wire dmem_req;
  wire dmem_we;
  wire [31:0] dmem_addr;
  wire [127:0] dmem_wdata;

  dcache dut (
    .clk(clk),
    .rst_n(rst_n),
    .dc_addr(dc_addr),
    .dc_wdata(dc_wdata),
    .dc_be(dc_be),
    .dc_we(dc_we),
    .dc_re(dc_re),
    .dc_valid(dc_valid),
    .dmem_rdata(dmem_rdata),
    .dmem_ready(dmem_ready),
    .dc_rdata(dc_rdata),
    .dc_ready(dc_ready),
    .dc_hit(dc_hit),
    .dcache_miss(dcache_miss),
    .dmem_req(dmem_req),
    .dmem_we(dmem_we),
    .dmem_addr(dmem_addr),
    .dmem_wdata(dmem_wdata)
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

  reg [127:0] dmem [0:4095]; integer dmem_cnt = 0, dmem_reads = 0, dmem_writes = 0, dmem_lat = 5;
  reg [31:0] dmem_a0, dmem_wat = 0; reg dmem_we0; reg [127:0] dmem_d0; reg dmem_moved = 0, dmem_off = 0;
  always @(posedge clk) begin
    if (rst_n && dmem_req === 1 && !dmem_ready) begin
      if (dmem_cnt == 0) begin dmem_a0 = dmem_addr; dmem_we0 = dmem_we; dmem_d0 = dmem_wdata; end
      else if (dmem_addr !== dmem_a0 || dmem_we !== dmem_we0 || (dmem_we0 && dmem_wdata !== dmem_d0)) dmem_moved = 1;
      dmem_cnt = dmem_cnt + 1;
      if (dmem_cnt >= dmem_lat) begin
        dmem_cnt = 0; if (dmem_a0[3:0] !== 0) dmem_off = 1;
        if (dmem_we0 === 1) begin dmem[dmem_a0[15:4]] = dmem_d0; dmem_writes = dmem_writes + 1; dmem_wat = dmem_a0; end
        else begin dmem_rdata <= #1 dmem[dmem_a0[15:4]]; dmem_reads = dmem_reads + 1; end
        dmem_ready <= #1 1;
      end
    end else begin dmem_cnt = 0; dmem_ready <= #1 0; end
  end
  function [31:0] init(input [31:0] a); init = 32'h5A000000 + {a[31:2], 2'b00}; endfunction   // word first stored at address a
  integer fi; task fill; for (fi = 0; fi < 4096; fi = fi + 1) dmem[fi] = {init(16*fi+12), init(16*fi+8), init(16*fi+4), init(16*fi)}; endtask
  integer cyc; reg [31:0] r; reg bad_miss = 0;
  task fresh; begin dc_valid = 0; dc_we = 0; dc_re = 0; do_reset; fill; dmem_reads = 0; dmem_writes = 0; dmem_moved = 0; dmem_off = 0; bad_miss = 0; end endtask
  task acc(input we, input [31:0] a, input [31:0] d, input [3:0] be);
    begin
      dc_valid = 1; dc_we = we; dc_re = !we; dc_addr = a; dc_wdata = d; dc_be = be; cyc = 1; settle;
      while (dc_ready !== 1 && cyc < 400) begin if (dcache_miss !== 1) bad_miss = 1; tick; cyc = cyc + 1; settle; end
      if (cyc >= 400) eq(0, 1, $sformatf("dc_ready within 400 cycles for 0x%0h", a));
      r = dc_rdata;
    end
  endtask
  task rel; begin tick; dc_valid = 0; dc_we = 0; dc_re = 0; end endtask
  task rd(input [31:0] a, input [31:0] v); begin acc(0, a, 0, 4'hF); eq(r, v, $sformatf("load from 0x%0h", a)); rel; end endtask
  task wr(input [31:0] a, input [31:0] d, input [3:0] be); begin acc(1, a, d, be); rel; end endtask
  initial begin
    #1 rst_n = 0; dc_addr = 0; dc_wdata = 0; dc_be = 0; dc_we = 0; dc_re = 0; dc_valid = 0; dmem_rdata = 0; dmem_ready = 0; #1;   // start from known inputs
    fresh;   // lines 0x1040, 0x1840, 0x2040 and 0x2840 all share one set
    rd(32'h1044, init(32'h1044)); eq(dmem_reads, 1, "refills after a cold miss"); eq(bad_miss, 0, "waiting cycles where dcache_miss was not 1");
    acc(0, 32'h1044, 0, 4'hF); eq(r, init(32'h1044), "second load from 0x1044"); eq(dcache_miss, 0, "dcache_miss on a hit"); eq(dc_hit, 1, "dc_hit on a hit");
    if (cyc == 1) $display("@note Hits answer in the same cycle, so the one-cycle load-use stall works."); else $display("@note Hits take %0d cycles. The diagram's one-cycle load-use stall needs 1.", cyc); rel;
    rd(32'h1040, init(32'h1040)); rd(32'h1048, init(32'h1048)); rd(32'h104C, init(32'h104C)); eq(dmem_reads, 1, "refills after reading the whole line"); eq(dmem_off, 0, "line addresses with nonzero low bits");
    verdict("DC-01");
    fresh; rd(32'h1040, init(32'h1040)); rd(32'h1840, init(32'h1840)); eq(dmem_reads, 2, "refills for two lines"); rd(32'h1044, init(32'h1044)); rd(32'h1844, init(32'h1844)); eq(dmem_reads, 2, "refills after reading both lines again"); rd(32'h1050, init(32'h1050)); eq(dmem_reads, 3, "refills after touching the next set");
    verdict("DC-02");
    fresh; rd(32'h1040, init(32'h1040)); rd(32'h1840, init(32'h1840)); rd(32'h1040, init(32'h1040)); rd(32'h2040, init(32'h2040)); eq(dmem_reads, 3, "refills for three lines");
    rd(32'h1040, init(32'h1040)); eq(dmem_reads, 3, "refills when the recently used line is read again"); rd(32'h1840, init(32'h1840)); eq(dmem_reads, 4, "refills when the evicted line is read again");
    verdict("DC-03");
    fresh; rd(32'h1040, init(32'h1040)); rd(32'h1840, init(32'h1840)); rd(32'h2040, init(32'h2040)); rd(32'h2840, init(32'h2840)); eq(dmem_writes, 0, "write-backs of clean lines");
    verdict("DC-04");
    fresh; rd(32'h1040, init(32'h1040)); wr(32'h1048, 32'hD1D1D1D1, 4'hF); eq(dmem_writes, 0, "write-backs before any eviction"); rd(32'h1840, init(32'h1840)); rd(32'h2040, init(32'h2040));
    eq(dmem_writes, 1, "write-backs after evicting a dirty line"); if (dmem_writes > 0) eq(dmem_wat, 32'h1040, "address written back");
    eq(dmem[12'h104], {init(32'h104C), 32'hD1D1D1D1, init(32'h1044), init(32'h1040)}, "backing line after the write-back"); rd(32'h1048, 32'hD1D1D1D1); rd(32'h1840, init(32'h1840)); eq(dmem_writes, 1, "write-backs after the line is clean again");
    verdict("DC-05");
    fresh; wr(32'h1044, 32'h0000AB00, 4'b0010); eq(dmem_reads, 1, "refills for a store miss"); eq(dmem_writes, 0, "write-backs for a store miss");
    rd(32'h1044, (init(32'h1044) & 32'hFFFF00FF) | 32'h0000AB00); rd(32'h1040, init(32'h1040)); wr(32'h1044, 32'h77660000, 4'b1100); rd(32'h1044, 32'h7766AB44); eq(dmem_reads, 1, "refills after the line is present");
    verdict("DC-06");
    fresh; acc(1, 32'h1040, 32'h0BADCAFE, 4'hF); repeat (6) tick; settle; eq(dmem_reads, 1, "refills while the store is held"); eq(dmem_writes, 0, "write-backs while the store is held"); rel; rd(32'h1040, 32'h0BADCAFE);
    rd(32'h1840, init(32'h1840)); acc(0, 32'h2040, 0, 4'hF); repeat (6) tick; settle; eq(dmem_writes, 1, "write-backs while the load is held"); eq(dmem_reads, 3, "refills while the load is held"); eq(dc_rdata, init(32'h2040), "dc_rdata while held"); rel;
    eq(dmem_moved, 0, "line requests that changed before dmem_ready");
    verdict("CACHE-03"); $finish;
  end
endmodule
