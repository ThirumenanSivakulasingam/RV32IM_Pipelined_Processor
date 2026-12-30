`timescale 1ns/1ps
// Self-checking testbench for immediate_gen, made by the RV32IM build board
module tb_immediate_gen;
  reg  [31:0] instr;
  wire [31:0] imm;

  immediate_gen dut (
    .instr(instr),
    .imm(imm)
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

  initial begin
    #1 instr = 0; #1;   // start from known inputs
    instr = 32'h80030293; #5 eq(imm, 32'hFFFFF800, "ADDI -2048");
    instr = 32'h7FF30293; #5 eq(imm, 32'h7FF, "ADDI 2047");
    instr = 32'hFFF30293; #5 eq(imm, 32'hFFFFFFFF, "ADDI -1");
    instr = 32'h30293; #5 eq(imm, 32'h0, "ADDI 0");
    instr = 32'h530293; #5 eq(imm, 32'h5, "ADDI 5");
    instr = 32'hFFC32283; #5 eq(imm, 32'hFFFFFFFC, "LW offset -4");
    instr = 32'h800302E7; #5 eq(imm, 32'hFFFFF800, "JALR offset -2048");
    instr = 32'h80532023; #5 eq(imm, 32'hFFFFF800, "SW offset -2048");
    instr = 32'h7E532FA3; #5 eq(imm, 32'h7FF, "SW offset 2047");
    instr = 32'hFE532FA3; #5 eq(imm, 32'hFFFFFFFF, "SW offset -1");
    instr = 32'h532FA3; #5 eq(imm, 32'h1F, "SW offset 31");
    instr = 32'h2532023; #5 eq(imm, 32'h20, "SW offset 32");
    verdict("IMM-01");
    instr = 32'h80628063; #5 eq(imm, 32'hFFFFF000, "BEQ offset -4096");
    instr = 32'h7E628FE3; #5 eq(imm, 32'hFFE, "BEQ offset 4094");
    instr = 32'hFE628FE3; #5 eq(imm, 32'hFFFFFFFE, "BEQ offset -2");
    instr = 32'h628463; #5 eq(imm, 32'h8, "BEQ offset 8");
    instr = 32'h6280E3; #5 eq(imm, 32'h800, "BEQ offset 2048");
    instr = 32'h806280E3; #5 eq(imm, 32'hFFFFF800, "BEQ offset -2048");
    instr = 32'h800000EF; #5 eq(imm, 32'hFFF00000, "JAL offset -1048576");
    instr = 32'h7FFFF0EF; #5 eq(imm, 32'hFFFFE, "JAL offset 1048574");
    instr = 32'hFFFFF0EF; #5 eq(imm, 32'hFFFFFFFE, "JAL offset -2");
    instr = 32'h8000EF; #5 eq(imm, 32'h8, "JAL offset 8");
    instr = 32'h1000EF; #5 eq(imm, 32'h800, "JAL offset 2048");
    instr = 32'h10EF; #5 eq(imm, 32'h1000, "JAL offset 4096");
    instr = 32'h800FF0EF; #5 eq(imm, 32'hFFFFF000, "JAL offset -4096");
    verdict("IMM-02");
    instr = 32'h123452B7; #5 eq(imm, 32'h12345000, "LUI 12345");
    instr = 32'h12345297; #5 eq(imm, 32'h12345000, "AUIPC 12345");
    instr = 32'h800002B7; #5 eq(imm, 32'h80000000, "LUI 80000");
    instr = 32'h80000297; #5 eq(imm, 32'h80000000, "AUIPC 80000");
    instr = 32'hFFFFF2B7; #5 eq(imm, 32'hFFFFF000, "LUI fffff");
    instr = 32'hFFFFF297; #5 eq(imm, 32'hFFFFF000, "AUIPC fffff");
    instr = 32'h12B7; #5 eq(imm, 32'h1000, "LUI 1");
    instr = 32'h1297; #5 eq(imm, 32'h1000, "AUIPC 1");
    verdict("IMM-03");
    instr = 32'h31293; #5 eq(imm[4:0], 0, "SLLI shift amount 0");
    instr = 32'h35293; #5 eq(imm[4:0], 0, "SRLI shift amount 0");
    instr = 32'h40035293; #5 eq(imm[4:0], 0, "SRAI shift amount 0");
    instr = 32'h131293; #5 eq(imm[4:0], 1, "SLLI shift amount 1");
    instr = 32'h135293; #5 eq(imm[4:0], 1, "SRLI shift amount 1");
    instr = 32'h40135293; #5 eq(imm[4:0], 1, "SRAI shift amount 1");
    instr = 32'h1F31293; #5 eq(imm[4:0], 31, "SLLI shift amount 31");
    instr = 32'h1F35293; #5 eq(imm[4:0], 31, "SRLI shift amount 31");
    instr = 32'h41F35293; #5 eq(imm[4:0], 31, "SRAI shift amount 31");
    verdict("IMM-04"); $finish;
  end
endmodule
