`timescale 1ns/1ps
// Self-checking testbench for hazard_unit, made by the RV32IM build board
module tb_hazard_unit;
  reg  load_use_stall;
  reg  pc_src;
  reg  icache_miss;
  reg  dcache_miss;
  reg  md_busy;
  wire pc_en;
  wire ifid_en;
  wire ifid_flush;
  wire idex_en;
  wire idex_flush;
  wire exmem_en;
  wire exmem_flush;
  wire memwb_en;
  wire memwb_flush;

  hazard_unit dut (
    .load_use_stall(load_use_stall),
    .pc_src(pc_src),
    .icache_miss(icache_miss),
    .dcache_miss(dcache_miss),
    .md_busy(md_busy),
    .pc_en(pc_en),
    .ifid_en(ifid_en),
    .ifid_flush(ifid_flush),
    .idex_en(idex_en),
    .idex_flush(idex_flush),
    .exmem_en(exmem_en),
    .exmem_flush(exmem_flush),
    .memwb_en(memwb_en),
    .memwb_flush(memwb_flush)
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

  // expected order: pc_en, ifid_en, ifid_flush, idex_en, idex_flush, exmem_en, exmem_flush, memwb_en, memwb_flush. x = either is fine
  task s(input lu, input br, input ic, input dc, input md, input [8:0] e, input string what);
    begin
      load_use_stall = lu; pc_src = br; icache_miss = ic; dcache_miss = dc; md_busy = md; #5;
      if (e[8] !== 1'bx) eq(pc_en, e[8], $sformatf("pc_en: %s", what)); if (e[7] !== 1'bx) eq(ifid_en, e[7], $sformatf("ifid_en: %s", what)); if (e[6] !== 1'bx) eq(ifid_flush, e[6], $sformatf("ifid_flush: %s", what));
      if (e[5] !== 1'bx) eq(idex_en, e[5], $sformatf("idex_en: %s", what)); if (e[4] !== 1'bx) eq(idex_flush, e[4], $sformatf("idex_flush: %s", what)); if (e[3] !== 1'bx) eq(exmem_en, e[3], $sformatf("exmem_en: %s", what));
      if (e[2] !== 1'bx) eq(exmem_flush, e[2], $sformatf("exmem_flush: %s", what)); if (e[1] !== 1'bx) eq(memwb_en, e[1], $sformatf("memwb_en: %s", what)); if (e[0] !== 1'bx) eq(memwb_flush, e[0], $sformatf("memwb_flush: %s", what));
    end
  endtask
  initial begin
    #1 load_use_stall = 0; pc_src = 0; icache_miss = 0; dcache_miss = 0; md_busy = 0; #1;   // start from known inputs
    s(0,0,0,0,0, 9'b1_10_10_10_10, "nothing to wait for");
    s(1,0,0,0,0, 9'b0_00_x1_10_10, "load-use");
    s(0,0,0,1,0, 9'b0_00_00_00_00, "D-cache wait");
    s(0,0,0,0,1, 9'b0_00_00_x1_10, "multiply or divide wait");
    s(0,0,1,0,0, 9'b0_xx_10_10_10, "I-cache wait"); eq(ifid_en | ifid_flush, 1, "ifid_en or ifid_flush: I-cache wait, the old instruction must leave ID");
    verdict("HZ-01");
    s(0,1,0,0,0, 9'b1_x1_x1_10_10, "redirect"); s(1,1,0,0,0, 9'b1_x1_x1_10_10, "redirect with load-use"); s(0,1,1,0,0, 9'b1_x1_x1_10_10, "redirect during an I-cache wait");
    verdict("HZ-02");
    s(0,1,0,1,0, 9'b0_00_00_00_00, "D-cache wait with a redirect"); s(0,0,0,1,1, 9'b0_00_00_00_00, "D-cache wait with a divide"); s(1,0,0,1,0, 9'b0_00_00_00_00, "D-cache wait with load-use"); s(0,0,1,1,0, 9'b0_00_00_00_00, "D-cache wait with an I-cache wait");
    s(1,0,1,0,0, 9'b0_00_x1_10_10, "load-use with an I-cache wait"); s(0,0,1,0,1, 9'b0_00_00_x1_10, "divide with an I-cache wait");
    verdict("HZ-03"); $finish;
  end
endmodule
