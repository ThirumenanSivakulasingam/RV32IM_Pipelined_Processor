`timescale 1ns/1ps
// Self-checking testbench for icache, made by the RV32IM build board
module tb_icache;
  reg  clk = 0;
  reg  rst_n;
  reg  [31:0] pc;
  reg  [127:0] imem_rdata;
  reg  imem_ready;
  wire [31:0] instr;
  wire icache_hit;
  wire icache_miss;
  wire imem_req;
  wire [31:0] imem_addr;

  icache dut (
    .clk(clk),
    .rst_n(rst_n),
    .pc(pc),
    .imem_rdata(imem_rdata),
    .imem_ready(imem_ready),
    .instr(instr),
    .icache_hit(icache_hit),
    .icache_miss(icache_miss),
    .imem_req(imem_req),
    .imem_addr(imem_addr)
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

  reg [127:0] imem [0:4095]; integer imem_cnt = 0, imem_reads = 0, imem_writes = 0, imem_lat = 5;
  reg [31:0] imem_a0, imem_wat = 0; reg imem_we0; reg [127:0] imem_d0; reg imem_moved = 0, imem_off = 0;
  always @(posedge clk) begin
    if (rst_n && imem_req === 1 && !imem_ready) begin
      if (imem_cnt == 0) begin imem_a0 = imem_addr; imem_we0 = 0; end
      else if (imem_addr !== imem_a0) imem_moved = 1;
      imem_cnt = imem_cnt + 1;
      if (imem_cnt >= imem_lat) begin
        imem_cnt = 0; if (imem_a0[3:0] !== 0) imem_off = 1;
        begin imem_rdata <= #1 imem[imem_a0[15:4]]; imem_reads = imem_reads + 1; end
        imem_ready <= #1 1;
      end
    end else begin imem_cnt = 0; imem_ready <= #1 0; end
  end
  function [31:0] init(input [31:0] a); init = 32'h5A000000 + {a[31:2], 2'b00}; endfunction   // word first stored at address a
  integer fi; task fill; for (fi = 0; fi < 4096; fi = fi + 1) imem[fi] = {init(16*fi+12), init(16*fi+8), init(16*fi+4), init(16*fi)}; endtask
  integer n; reg wrong = 0, badmiss = 0;
  always @(posedge clk) if (rst_n) begin
    if (icache_hit === 1 && instr !== init(pc)) wrong = 1;
    if (icache_hit === icache_miss) badmiss = 1;
  end
  task rd(input [31:0] a);
    begin
      pc = a; n = 0; settle;
      while (icache_hit !== 1 && n < 400) begin tick; n = n + 1; settle; end
      if (n >= 400) eq(0, 1, $sformatf("icache_hit within 400 cycles for 0x%0h", a));
      eq(instr, init(a), $sformatf("instr at 0x%0h", a)); tick;
    end
  endtask
  task fresh; begin pc = 32'h40; rst_n = 0; tick; tick; tick; fill; imem_reads = 0; imem_moved = 0; imem_off = 0; wrong = 0; badmiss = 0; rst_n = 1; end endtask
  initial begin
    #1 rst_n = 0; pc = 0; imem_rdata = 0; imem_ready = 0; #1;   // start from known inputs
    fresh; rd(32'h40); eq(imem_reads, 1, "refills after a cold miss"); eq(n >= 1, 1, "a cold miss waits"); rd(32'h40); eq(n, 0, "wait cycles on a hit"); eq(imem_reads, 1, "refills after the hit"); eq(badmiss, 0, "cycles where icache_miss was not the opposite of icache_hit"); eq(imem_off, 0, "line addresses with nonzero low bits");
    verdict("IC-01");
    rd(32'h44); rd(32'h48); rd(32'h4C); eq(imem_reads, 1, "refills for one line"); rd(32'h50); eq(imem_reads, 2, "refills after the next line");
    verdict("IC-02");
    fresh; rd(32'h40); rd(32'h1040); eq(imem_reads, 2, "refills for two lines on one index"); rd(32'h40); eq(imem_reads, 3, "refills after going back"); rd(32'h44);
    verdict("IC-03");
    fresh; imem_lat = 25; rd(32'h80); eq(n >= 25, 1, "waits for slow memory"); rd(32'h84); eq(imem_reads, 1, "requests for one slow line"); eq(imem_moved, 0, "imem_addr changes before imem_ready"); imem_lat = 5;
    verdict("IC-04");
    fresh; pc = 32'h200; tick; tick; rd(32'h340); rd(32'h344); rd(32'h200); eq(wrong, 0, "cycles where icache_hit came with the wrong instruction"); eq(imem_moved, 0, "imem_addr changes before imem_ready");
    verdict("IC-05"); $finish;
  end
endmodule
