`timescale 1ns/1ps
// Self-checking testbench for pipeline_control, made by the RV32IM build board
module tb_pipeline_control;
  reg  clk = 0;
  reg  rst_n;
  reg  valid_ex;
  reg  [1:0] res_sel_ex;
  reg  mul_done;
  reg  div_done;
  reg  exmem_en;
  wire mul_start;
  wire div_start;
  wire md_busy;

  pipeline_control dut (
    .clk(clk),
    .rst_n(rst_n),
    .valid_ex(valid_ex),
    .res_sel_ex(res_sel_ex),
    .mul_done(mul_done),
    .div_done(div_done),
    .exmem_en(exmem_en),
    .mul_start(mul_start),
    .div_start(div_start),
    .md_busy(md_busy)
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

  integer lat = 4, left = 0, starts = 0, wrongs = 0, n, i; reg held = 0, pulse = 0;
  wire start = mul_start | div_start;
  always @* begin exmem_en = !md_busy && !held; mul_done = (pulse || (lat == 0 && mul_start)) && res_sel_ex == 1; div_done = (pulse || (lat == 0 && div_start)) && res_sel_ex == 2; end
  always @(posedge clk) begin   // unit stand-in: done for one cycle, lat cycles after start
    if (start === 1) starts = starts + 1; if ((mul_start === 1 && res_sel_ex != 1) || (div_start === 1 && res_sel_ex != 2)) wrongs = wrongs + 1;
    pulse <= #1 0; if (!rst_n) left = 0; else if (start === 1 && lat > 0) left = lat; if (left > 0) begin left = left - 1; if (left == 0) pulse <= #1 1; end
  end
  // one multiply (1) or divide (2) in EX; hold = extra cycles MEM refuses it after done
  task run(input [1:0] k, input integer l, input integer hold);
    begin
      lat = l; valid_ex = 1; res_sel_ex = k; starts = 0; held = hold > 0; n = 0; settle;
      while (md_busy !== 0 && n < 100) begin tick; n = n + 1; settle; end
      eq(n < 100, 1, "md_busy goes low after done"); eq(n >= l, 1, "md_busy stays high until done");
      for (i = 0; i < hold; i = i + 1) begin tick; settle; eq(md_busy, 0, "md_busy while a finished instruction is held"); end
      held = 0; tick; eq(starts, 1, "start pulses for one instruction");
    end
  endtask
  initial begin
    #1 rst_n = 0; valid_ex = 0; res_sel_ex = 0; mul_done = 0; div_done = 0; exmem_en = 0; #1;   // start from known inputs
    do_reset; run(1, 4, 0); run(2, 10, 0); run(1, 4, 5); run(1, 1, 3); run(2, 6, 0); run(1, 0, 0); run(1, 0, 3);
    starts = 0; res_sel_ex = 0; repeat (4) begin settle; eq(md_busy, 0, "md_busy for an ADD"); tick; end valid_ex = 0; res_sel_ex = 1; repeat (4) begin settle; eq(md_busy, 0, "md_busy for a bubble"); tick; end
    eq(starts, 0, "start pulses without a valid multiply or divide"); eq(wrongs, 0, "starts sent to the wrong unit");
    verdict("LL-01");
    lat = 20; valid_ex = 1; res_sel_ex = 2; repeat (5) tick; valid_ex = 0; held = 1; do_reset; settle; eq(md_busy, 0, "md_busy after a reset"); tick; run(2, 6, 0);
    verdict("LL-02"); $finish;
  end
endmodule
