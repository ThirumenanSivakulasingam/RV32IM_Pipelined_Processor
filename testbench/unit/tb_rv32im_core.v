`timescale 1ns/1ps
// Self-checking testbench for rv32im_core, made by the RV32IM build board
module tb_rv32im_core;
  reg  clk = 0;
  reg  rst_n;
  reg  [127:0] imem_rdata;
  reg  imem_ready;
  reg  [127:0] dmem_rdata;
  reg  dmem_ready;
  wire imem_req;
  wire [31:0] imem_addr;
  wire dmem_req;
  wire dmem_we;
  wire [31:0] dmem_addr;
  wire [127:0] dmem_wdata;

  rv32im_core dut (
    .clk(clk),
    .rst_n(rst_n),
    .imem_rdata(imem_rdata),
    .imem_ready(imem_ready),
    .dmem_rdata(dmem_rdata),
    .dmem_ready(dmem_ready),
    .imem_req(imem_req),
    .imem_addr(imem_addr),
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
  integer i, n;
  task word(input integer k, input [31:0] w); imem[k / 4][32 * (k % 4) +: 32] = w; endtask
  task load0; begin   // SYS-01
    word(0, 32'h6400093);    word(1, 32'hFF900113);    word(2, 32'h123451B7);    word(3, 32'h13);
    word(4, 32'h13);    word(5, 32'h13);    word(6, 32'h13);    word(7, 32'h208533);
    word(8, 32'h402085B3);    word(9, 32'h20F633);    word(10, 32'h20E6B3);    word(11, 32'h20C733);
    word(12, 32'h1127B3);    word(13, 32'h113833);    word(14, 32'h13);    word(15, 32'h13);
    word(16, 32'h13);    word(17, 32'h13);    word(18, 32'h409893);    word(19, 32'h1C15913);
    word(20, 32'h40115993);    word(21, 32'h67818A13);    word(22, 32'h508013);    word(23, 32'h13);
    word(24, 32'h13);    word(25, 32'h13);    word(26, 32'h13);    word(27, 32'hAB3);
    word(28, 32'hB17);    word(29, 32'hB97);    word(30, 32'h13);    word(31, 32'h13);
    word(32, 32'h13);    word(33, 32'h13);    word(34, 32'h416B8B33);    word(35, 32'hB93);
    word(36, 32'h13);    word(37, 32'h13);    word(38, 32'h13);    word(39, 32'h13);
    word(40, 32'hF13);    word(41, 32'h1FB7);    word(42, 32'hAFA023);    word(43, 32'hBFA223);
    word(44, 32'hCFA423);    word(45, 32'hDFA623);    word(46, 32'hEFA823);    word(47, 32'hFFAA23);
    word(48, 32'h10FAC23);    word(49, 32'h11FAE23);    word(50, 32'h32FA023);    word(51, 32'h33FA223);
    word(52, 32'h34FA423);    word(53, 32'h35FA623);    word(54, 32'h36FA823);    word(55, 32'h37FAA23);
    word(56, 32'h2E37);    word(57, 32'h3EB7);    word(58, 32'hE2003);    word(59, 32'hEA003);
    word(60, 32'h10E2003);    word(61, 32'h10EA003);    word(62, 32'h20E2003);    word(63, 32'h20EA003);
    word(64, 32'h30E2003);    word(65, 32'h30EA003);    word(66, 32'hDE6F4DB7);    word(67, 32'hEEFD8D93);
    word(68, 32'h5BFA823);    word(69, 32'h50E2003);    word(70, 32'h50EA003);    word(71, 32'h13);
    word(72, 32'hFFDFF06F);
  end endtask
  task load1; begin   // SYS-03
    word(0, 32'h513);    word(1, 32'h500093);    word(2, 32'h350513);    word(3, 32'hFFF08093);
    word(4, 32'hFE009CE3);    word(5, 32'h593);    word(6, 32'h663);    word(7, 32'h6300593);
    word(8, 32'hB02023);    word(9, 32'h100613);    word(10, 32'hC04463);    word(11, 32'h4D00613);
    word(12, 32'hC05863);    word(13, 32'h200693);    word(14, 32'h6E463);    word(15, 32'hC6F463);
    word(16, 32'h4200693);    word(17, 32'hC002EF);    word(18, 32'h178713);    word(19, 32'h100006F);
    word(20, 32'h2800793);    word(21, 32'h28367);    word(22, 32'h3700793);    word(23, 32'h397);
    word(24, 32'h900813);    word(25, 32'h1038467);    word(26, 32'h2100813);    word(27, 32'h407408B3);
    word(28, 32'h913);    word(29, 32'h993);    word(30, 32'hA13);    word(31, 32'hA93);
    word(32, 32'hB13);    word(33, 32'hB93);    word(34, 32'hF13);    word(35, 32'h1FB7);
    word(36, 32'hAFA023);    word(37, 32'hBFA223);    word(38, 32'hCFA423);    word(39, 32'hDFA623);
    word(40, 32'hEFA823);    word(41, 32'hFFAA23);    word(42, 32'h10FAC23);    word(43, 32'h11FAE23);
    word(44, 32'h32FA023);    word(45, 32'h33FA223);    word(46, 32'h34FA423);    word(47, 32'h35FA623);
    word(48, 32'h36FA823);    word(49, 32'h37FAA23);    word(50, 32'h2E37);    word(51, 32'h3EB7);
    word(52, 32'hE2003);    word(53, 32'hEA003);    word(54, 32'h10E2003);    word(55, 32'h10EA003);
    word(56, 32'h20E2003);    word(57, 32'h20EA003);    word(58, 32'h30E2003);    word(59, 32'h30EA003);
    word(60, 32'hDE6F4DB7);    word(61, 32'hEEFD8D93);    word(62, 32'h5BFA823);    word(63, 32'h50E2003);
    word(64, 32'h50EA003);    word(65, 32'h13);    word(66, 32'hFFDFF06F);
  end endtask
  task load2; begin   // SYS-04
    word(0, 32'hFEC00093);    word(1, 32'h600113);    word(2, 32'h800001B7);    word(3, 32'hFFF00213);
    word(4, 32'h2208533);    word(5, 32'h22095B3);    word(6, 32'h220B633);    word(7, 32'h220A6B3);
    word(8, 32'h220C733);    word(9, 32'h220E7B3);    word(10, 32'h220D833);    word(11, 32'h220F8B3);
    word(12, 32'h200C933);    word(13, 32'h200E9B3);    word(14, 32'h241CA33);    word(15, 32'h241EAB3);
    word(16, 32'h2E50B33);    word(17, 32'h1B0B13);    word(18, 32'h22B4BB3);    word(19, 32'hF13);
    word(20, 32'h1FB7);    word(21, 32'hAFA023);    word(22, 32'hBFA223);    word(23, 32'hCFA423);
    word(24, 32'hDFA623);    word(25, 32'hEFA823);    word(26, 32'hFFAA23);    word(27, 32'h10FAC23);
    word(28, 32'h11FAE23);    word(29, 32'h32FA023);    word(30, 32'h33FA223);    word(31, 32'h34FA423);
    word(32, 32'h35FA623);    word(33, 32'h36FA823);    word(34, 32'h37FAA23);    word(35, 32'h2E37);
    word(36, 32'h3EB7);    word(37, 32'hE2003);    word(38, 32'hEA003);    word(39, 32'h10E2003);
    word(40, 32'h10EA003);    word(41, 32'h20E2003);    word(42, 32'h20EA003);    word(43, 32'h30E2003);
    word(44, 32'h30EA003);    word(45, 32'hDE6F4DB7);    word(46, 32'hEEFD8D93);    word(47, 32'h5BFA823);
    word(48, 32'h50E2003);    word(49, 32'h50EA003);    word(50, 32'h13);    word(51, 32'hFFDFF06F);

  end endtask
  task load3; begin   // SYS-06
    word(0, 32'h100093);    word(1, 32'h1080B3);    word(2, 32'h1080B3);    word(3, 32'h108533);
    word(4, 32'h24B7);    word(5, 32'hA4A023);    word(6, 32'h4A103);    word(7, 32'h2105B3);
    word(8, 32'h4A183);    word(9, 32'h34A223);    word(10, 32'h44A603);    word(11, 32'h500213);
    word(12, 32'h600213);    word(13, 32'h4206B3);    word(14, 32'h700293);    word(15, 32'h428663);
    word(16, 32'h128713);    word(17, 32'h80006F);    word(18, 32'h6300713);    word(19, 32'h40036F);
    word(20, 32'h30793);    word(21, 32'h397);    word(22, 32'h40F387B3);    word(23, 32'h900013);
    word(24, 32'h833);    word(25, 32'h44A403);    word(26, 32'hA41463);    word(27, 32'h300893);
    word(28, 32'h11484A3);    word(29, 32'h94C903);    word(30, 32'h49983);    word(31, 32'h4A37);
    word(32, 32'hB00A93);    word(33, 32'hA2B03);    word(34, 32'h15A8B33);    word(35, 32'h216CBB3);
    word(36, 32'h35B8AB3);    word(37, 32'h1A8A13);    word(38, 32'hF13);    word(39, 32'h1FB7);
    word(40, 32'hAFA023);    word(41, 32'hBFA223);    word(42, 32'hCFA423);    word(43, 32'hDFA623);
    word(44, 32'hEFA823);    word(45, 32'hFFAA23);    word(46, 32'h10FAC23);    word(47, 32'h11FAE23);
    word(48, 32'h32FA023);    word(49, 32'h33FA223);    word(50, 32'h34FA423);    word(51, 32'h35FA623);
    word(52, 32'h36FA823);    word(53, 32'h37FAA23);    word(54, 32'h2E37);    word(55, 32'h3EB7);
    word(56, 32'hE2003);    word(57, 32'hEA003);    word(58, 32'h10E2003);    word(59, 32'h10EA003);
    word(60, 32'h20E2003);    word(61, 32'h20EA003);    word(62, 32'h30E2003);    word(63, 32'h30EA003);
    word(64, 32'hDE6F4DB7);    word(65, 32'hEEFD8D93);    word(66, 32'h5BFA823);    word(67, 32'h50E2003);
    word(68, 32'h50EA003);    word(69, 32'h13);    word(70, 32'hFFDFF06F);
  end endtask
  task prep; begin rst_n = 0; repeat (3) tick; for (i = 0; i < 4096; i = i + 1) begin imem[i] = {4{32'h00000013}}; dmem[i] = 0; end end endtask
  // run until the marker reaches memory. The instruction image repeats every 64 KiB, so any boot address on such a boundary works
  task go;
    begin
      tick; rst_n = 1; n = 0;
      while (dmem[12'h105][31:0] !== 32'hDE6F3EEF && n < 20000) begin tick; n = n + 1; end
      eq(n < 20000, 1, "the program reaches its end within 20000 cycles");
    end
  endtask
  task res(input integer k, input [31:0] e); eq(dmem[12'h100 + k / 4][32 * (k % 4) +: 32], e, $sformatf("x%0d at the end", 10 + k)); endtask
  initial begin
    #1 rst_n = 0; imem_rdata = 0; imem_ready = 0; dmem_rdata = 0; dmem_ready = 0; #1;   // start from known inputs
    prep; load0; go; $display("@note SYS-01 took %0d cycles.", n);
    res(0, 32'h5D); res(1, 32'h6B); res(2, 32'h60); res(3, 32'hFFFFFFFD); res(4, 32'hFFFFFF9D); res(5, 32'h1); res(6, 32'h0); res(7, 32'h640); res(8, 32'hF); res(9, 32'hFFFFFFFC); res(10, 32'h12345678); res(11, 32'h0); res(12, 32'h4); res(13, 32'h0);
    verdict("SYS-01");
    prep; load1; go; $display("@note SYS-03 took %0d cycles.", n);
    res(0, 32'hF); res(1, 32'h0); res(2, 32'h1); res(3, 32'h2); res(4, 32'h29); res(5, 32'h28); res(6, 32'h9); res(7, 32'hC); res(8, 32'h0); res(9, 32'h0); res(10, 32'h0); res(11, 32'h0); res(12, 32'h0); res(13, 32'h0);
    verdict("SYS-03");
    prep; load2; go; $display("@note SYS-04 took %0d cycles.", n);
    res(0, 32'hFFFFFF88); res(1, 32'hFFFFFFFF); res(2, 32'h5); res(3, 32'hFFFFFFFF); res(4, 32'hFFFFFFFD); res(5, 32'hFFFFFFFE); res(6, 32'h2AAAAAA7); res(7, 32'h2); res(8, 32'hFFFFFFFF); res(9, 32'hFFFFFFEC); res(10, 32'h80000000); res(11, 32'h0); res(12, 32'h169); res(13, 32'h3C);
    verdict("SYS-04");
    prep; load3; go; $display("@note SYS-06 took %0d cycles.", n);
    res(0, 32'h8); res(1, 32'h10); res(2, 32'h8); res(3, 32'hC); res(4, 32'h8); res(5, 32'h4); res(6, 32'h0); res(7, 32'h3); res(8, 32'h3); res(9, 32'h8); res(10, 32'h22); res(11, 32'h21); res(12, 32'h16); res(13, 32'h3);
    verdict("SYS-06");
    $finish;
  end
endmodule
