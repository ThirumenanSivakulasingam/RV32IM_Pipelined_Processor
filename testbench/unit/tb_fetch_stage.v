`timescale 1ns/1ps
// Self-checking testbench for fetch_stage, made by the RV32IM build board
module tb_fetch_stage;
  reg  clk = 0;
  reg  rst_n;
  reg  pc_en;
  reg  pc_src;
  reg  [31:0] br_target;
  reg  [127:0] imem_rdata;
  reg  imem_ready;
  wire valid_if;
  wire [31:0] pc;
  wire [31:0] pc_plus4;
  wire [31:0] instr;
  wire icache_miss;
  wire imem_req;
  wire [31:0] imem_addr;

  fetch_stage dut (
    .clk(clk),
    .rst_n(rst_n),
    .pc_en(pc_en),
    .pc_src(pc_src),
    .br_target(br_target),
    .imem_rdata(imem_rdata),
    .imem_ready(imem_ready),
    .valid_if(valid_if),
    .pc(pc),
    .pc_plus4(pc_plus4),
    .instr(instr),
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
  integer got = 0, i; reg [31:0] want; reg first = 1;
  always @* pc_en = !icache_miss || pc_src;
  always @(posedge clk) if (rst_n && valid_if === 1 && !pc_src) begin   // one instruction handed to if_id
    if (first) begin want = pc; first = 0; end
    eq(pc, want, "pc handed to if_id"); eq(instr, init(want), $sformatf("instr at 0x%0h", want)); eq(pc_plus4, want + 4, "pc_plus4");
    want = want + 4; got = got + 1;
  end
  task jump(input [31:0] t); begin pc_src = 1; br_target = t; want = t; tick; pc_src = 0; end endtask
  initial begin
    #1 rst_n = 0; pc_en = 0; pc_src = 0; br_target = 0; imem_rdata = 0; imem_ready = 0; #1;   // start from known inputs
    fill; do_reset; repeat (60) tick; eq(got >= 8, 1, "at least 8 instructions fetched in 60 cycles");
    jump(32'h408); repeat (40) tick; jump(32'h800); repeat (3) tick; jump(32'h404);   // the last jump lands during a miss
    got = 0; repeat (40) tick; eq(got >= 4, 1, "at least 4 instructions fetched after the last jump");
    verdict("IF-01"); $finish;
  end
endmodule
