`timescale 1ns/1ps
// Self-checking testbench for load_store_unit, made by the RV32IM build board
module tb_load_store_unit;
  reg  valid_mem;
  reg  [31:0] mem_addr;
  reg  [31:0] store_data;
  reg  mem_read;
  reg  mem_write;
  reg  [1:0] mem_size;
  reg  mem_unsigned;
  reg  [31:0] dc_rdata;
  reg  dc_ready;
  reg  dc_hit;
  wire [31:0] dc_addr;
  wire [31:0] dc_wdata;
  wire [3:0] dc_be;
  wire dc_we;
  wire dc_re;
  wire dc_valid;
  wire [31:0] load_data;
  wire lsu_done;
  wire mem_misaligned;

  load_store_unit dut (
    .valid_mem(valid_mem),
    .mem_addr(mem_addr),
    .store_data(store_data),
    .mem_read(mem_read),
    .mem_write(mem_write),
    .mem_size(mem_size),
    .mem_unsigned(mem_unsigned),
    .dc_rdata(dc_rdata),
    .dc_ready(dc_ready),
    .dc_addr(dc_addr),
    .dc_wdata(dc_wdata),
    .dc_be(dc_be),
    .dc_we(dc_we),
    .dc_re(dc_re),
    .dc_valid(dc_valid),
    .load_data(load_data),
    .lsu_done(lsu_done),
    .mem_misaligned(mem_misaligned)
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

  integer i, k; reg [31:0] w; reg [7:0] b; reg [15:0] hw;
  task op(input rd, input wr, input [1:0] sz, input u, input [31:0] a, input [31:0] d);
    begin valid_mem = 1; mem_read = rd; mem_write = wr; mem_size = sz; mem_unsigned = u; mem_addr = a; store_data = d; #5; end
  endtask
  // what memory would hold after this store
  task merge(input [31:0] old); for (i = 0; i < 4; i = i + 1) w[8*i +: 8] = dc_be[i] === 1 ? dc_wdata[8*i +: 8] : old[8*i +: 8]; endtask
  initial begin
    #1 valid_mem = 0; mem_addr = 0; store_data = 0; mem_read = 0; mem_write = 0; mem_size = 0; mem_unsigned = 0; dc_rdata = 0; dc_ready = 0; dc_hit = 0; #1;   // start from known inputs
    dc_ready = 1; dc_rdata = 32'h80FF7F01;   // bytes 3..0: 80 FF 7F 01
    for (k = 0; k < 4; k = k + 1) begin
      b = dc_rdata >> (8 * k);
      op(1, 0, 0, 0, 32'h40 + k, 0); eq(load_data, {{24{b[7]}}, b}, $sformatf("LB from byte %0d", k)); eq(dc_addr, 32'h40, "dc_addr for LB");
      op(1, 0, 0, 1, 32'h40 + k, 0); eq(load_data, {24'b0, b}, $sformatf("LBU from byte %0d", k));
    end
    for (k = 0; k < 4; k = k + 2) begin
      hw = dc_rdata >> (8 * k);
      op(1, 0, 1, 0, 32'h40 + k, 0); eq(load_data, {{16{hw[15]}}, hw}, $sformatf("LH from byte %0d", k));
      op(1, 0, 1, 1, 32'h40 + k, 0); eq(load_data, {16'b0, hw}, $sformatf("LHU from byte %0d", k));
    end
    verdict("MEM-01");
    for (k = 0; k < 4; k = k + 1) begin
      op(0, 1, 0, 0, 32'h80 + k, 32'h123456AB); eq(dc_be, 4'b0001 << k, $sformatf("dc_be for SB to byte %0d", k)); eq(dc_wdata[8*k +: 8], 8'hAB, $sformatf("byte lane %0d for SB", k)); eq(dc_addr, 32'h80, "dc_addr for SB");
    end
    for (k = 0; k < 4; k = k + 2) begin
      op(0, 1, 1, 0, 32'h80 + k, 32'h1234BEEF); eq(dc_be, 4'b0011 << k, $sformatf("dc_be for SH to byte %0d", k)); eq(dc_wdata[8*k +: 16], 16'hBEEF, $sformatf("lanes for SH to byte %0d", k));
    end
    verdict("MEM-02");
    op(1, 0, 2, 0, 32'h44, 0); eq(load_data, 32'h80FF7F01, "LW"); eq(dc_re, 1, "dc_re for LW"); eq(dc_we, 0, "dc_we for LW"); eq(dc_valid, 1, "dc_valid for LW"); eq(dc_addr, 32'h44, "dc_addr for LW");
    eq(lsu_done, 1, "lsu_done when dc_ready = 1"); dc_ready = 0; #5 eq(lsu_done, 0, "lsu_done while the cache is busy"); dc_ready = 1;
    op(0, 1, 2, 0, 32'h48, 32'hCAFEF00D); eq(dc_wdata, 32'hCAFEF00D, "dc_wdata for SW"); eq(dc_be, 4'hF, "dc_be for SW"); eq(dc_we, 1, "dc_we for SW"); eq(dc_re, 0, "dc_re for SW"); eq(dc_valid, 1, "dc_valid for SW");
    verdict("MEM-03");
    op(0, 1, 0, 0, 32'h82, 32'h000000AB); merge(32'h11223344); eq(w, 32'h11AB3344, "word after SB to byte 2"); op(0, 1, 1, 0, 32'h80, 32'h0000BEEF); merge(32'h11223344); eq(w, 32'h1122BEEF, "word after SH to byte 0"); op(0, 1, 1, 0, 32'h82, 32'h0000BEEF); merge(32'h11223344); eq(w, 32'hBEEF3344, "word after SH to byte 2");
    verdict("MEM-04");
    for (k = 1; k < 4; k = k + 1) begin
      op(1, 0, 2, 0, 32'h40 + k, 0); eq(mem_misaligned, 1, $sformatf("mem_misaligned for LW at offset %0d", k)); eq(dc_valid, 0, "dc_valid for a misaligned LW");
      op(0, 1, 2, 0, 32'h40 + k, 0); eq(mem_misaligned, 1, $sformatf("mem_misaligned for SW at offset %0d", k)); eq(dc_valid, 0, "dc_valid for a misaligned SW");
    end
    op(1, 0, 1, 0, 32'h41, 0); eq(mem_misaligned, 1, "mem_misaligned for LH at offset 1"); eq(dc_valid, 0, "dc_valid for a misaligned LH"); op(0, 1, 1, 0, 32'h43, 0); eq(mem_misaligned, 1, "mem_misaligned for SH at offset 3"); eq(dc_valid, 0, "dc_valid for a misaligned SH");
    op(1, 0, 1, 0, 32'h42, 0); eq(mem_misaligned, 0, "mem_misaligned for LH at offset 2"); op(1, 0, 0, 0, 32'h43, 0); eq(mem_misaligned, 0, "mem_misaligned for LB at offset 3");
    op(0, 0, 2, 0, 32'h41, 0); eq(mem_misaligned, 0, "mem_misaligned when the instruction is not a load or store"); eq(dc_valid, 0, "dc_valid when the instruction is not a load or store"); eq(lsu_done, 1, "lsu_done when there is nothing to do");
    op(0, 1, 2, 0, 32'h40, 0); valid_mem = 0; #5 eq(dc_valid, 0, "dc_valid for a bubble");
    verdict("MEM-05"); $finish;
  end
endmodule
