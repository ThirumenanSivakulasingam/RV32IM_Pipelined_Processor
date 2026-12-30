`timescale 1ns/1ps
// Self-checking testbench for id_ex, made by the RV32IM build board
module tb_id_ex;
  reg  clk = 0;
  reg  rst_n;
  reg  idex_en;
  reg  idex_flush;
  reg  valid_id;
  reg  [31:0] pc_id;
  reg  [31:0] pc_plus4_id;
  reg  [31:0] rs1_data;
  reg  [31:0] rs2_data;
  reg  [31:0] imm;
  reg  [4:0] rs1;
  reg  [4:0] rs2;
  reg  [4:0] rd;
  reg  [3:0] alu_op;
  reg  alu_src_b;
  reg  [1:0] res_sel;
  reg  [1:0] mul_op;
  reg  [1:0] div_op;
  reg  [2:0] br_type;
  reg  is_branch;
  reg  is_jal;
  reg  is_jalr;
  reg  mem_read;
  reg  mem_write;
  reg  [1:0] mem_size;
  reg  mem_unsigned;
  reg  reg_write;
  reg  [1:0] wb_sel;
  reg  uses_rs1;
  reg  uses_rs2;
  reg  [2:0] event_id;
  wire valid_ex;
  wire [31:0] pc_ex;
  wire [31:0] pc_plus4_ex;
  wire [31:0] rs1_data_ex;
  wire [31:0] rs2_data_ex;
  wire [31:0] imm_ex;
  wire [4:0] rs1_ex;
  wire [4:0] rs2_ex;
  wire [4:0] rd_ex;
  wire [3:0] alu_op_ex;
  wire alu_src_b_ex;
  wire [1:0] res_sel_ex;
  wire [1:0] mul_op_ex;
  wire [1:0] div_op_ex;
  wire [2:0] br_type_ex;
  wire is_branch_ex;
  wire is_jal_ex;
  wire is_jalr_ex;
  wire mem_read_ex;
  wire mem_write_ex;
  wire [1:0] mem_size_ex;
  wire mem_unsigned_ex;
  wire reg_write_ex;
  wire [1:0] wb_sel_ex;
  wire uses_rs1_ex;
  wire uses_rs2_ex;
  wire [2:0] event_ex;

  id_ex dut (
    .clk(clk),
    .rst_n(rst_n),
    .idex_en(idex_en),
    .idex_flush(idex_flush),
    .valid_id(valid_id),
    .pc_id(pc_id),
    .pc_plus4_id(pc_plus4_id),
    .rs1_data(rs1_data),
    .rs2_data(rs2_data),
    .imm(imm),
    .rs1(rs1),
    .rs2(rs2),
    .rd(rd),
    .alu_op(alu_op),
    .alu_src_b(alu_src_b),
    .res_sel(res_sel),
    .mul_op(mul_op),
    .div_op(div_op),
    .br_type(br_type),
    .is_branch(is_branch),
    .is_jal(is_jal),
    .is_jalr(is_jalr),
    .mem_read(mem_read),
    .mem_write(mem_write),
    .mem_size(mem_size),
    .mem_unsigned(mem_unsigned),
    .reg_write(reg_write),
    .wb_sel(wb_sel),
    .uses_rs1(uses_rs1),
    .uses_rs2(uses_rs2),
    .event_id(event_id),
    .valid_ex(valid_ex),
    .pc_ex(pc_ex),
    .pc_plus4_ex(pc_plus4_ex),
    .rs1_data_ex(rs1_data_ex),
    .rs2_data_ex(rs2_data_ex),
    .imm_ex(imm_ex),
    .rs1_ex(rs1_ex),
    .rs2_ex(rs2_ex),
    .rd_ex(rd_ex),
    .alu_op_ex(alu_op_ex),
    .alu_src_b_ex(alu_src_b_ex),
    .res_sel_ex(res_sel_ex),
    .mul_op_ex(mul_op_ex),
    .div_op_ex(div_op_ex),
    .br_type_ex(br_type_ex),
    .is_branch_ex(is_branch_ex),
    .is_jal_ex(is_jal_ex),
    .is_jalr_ex(is_jalr_ex),
    .mem_read_ex(mem_read_ex),
    .mem_write_ex(mem_write_ex),
    .mem_size_ex(mem_size_ex),
    .mem_unsigned_ex(mem_unsigned_ex),
    .reg_write_ex(reg_write_ex),
    .wb_sel_ex(wb_sel_ex),
    .uses_rs1_ex(uses_rs1_ex),
    .uses_rs2_ex(uses_rs2_ex),
    .event_ex(event_ex)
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

  function [31:0] v(input integer k, input integer s); begin v = k * 32'h9E3779B1 + s * 32'h7F4A7C15; v = v ^ (v >> 13); end endfunction   // test pattern
  task drive(input integer k);
    begin
      valid_id = 1;
      pc_id = v(k, 0);
      pc_plus4_id = v(k, 1);
      rs1_data = v(k, 2);
      rs2_data = v(k, 3);
      imm = v(k, 4);
      rs1 = v(k, 5);
      rs2 = v(k, 6);
      rd = v(k, 7);
      alu_op = v(k, 8);
      alu_src_b = v(k, 9);
      res_sel = v(k, 10);
      mul_op = v(k, 11);
      div_op = v(k, 12);
      br_type = v(k, 13);
      is_branch = v(k, 14);
      is_jal = v(k, 15);
      is_jalr = v(k, 16);
      mem_read = v(k, 17);
      mem_write = v(k, 18);
      mem_size = v(k, 19);
      mem_unsigned = v(k, 20);
      reg_write = v(k, 21);
      wb_sel = v(k, 22);
      uses_rs1 = v(k, 23);
      uses_rs2 = v(k, 24);
      event_id = v(k, 25);
    end
  endtask
  reg [31:0] e;
  task look(input integer k, input string when_);
    begin
      settle; eq(valid_ex, 1, $sformatf("valid_ex %s", when_));
      e = v(k, 0); eq(pc_ex, e[$bits(pc_ex)-1:0], $sformatf("pc_ex %s", when_));
      e = v(k, 1); eq(pc_plus4_ex, e[$bits(pc_plus4_ex)-1:0], $sformatf("pc_plus4_ex %s", when_));
      e = v(k, 2); eq(rs1_data_ex, e[$bits(rs1_data_ex)-1:0], $sformatf("rs1_data_ex %s", when_));
      e = v(k, 3); eq(rs2_data_ex, e[$bits(rs2_data_ex)-1:0], $sformatf("rs2_data_ex %s", when_));
      e = v(k, 4); eq(imm_ex, e[$bits(imm_ex)-1:0], $sformatf("imm_ex %s", when_));
      e = v(k, 5); eq(rs1_ex, e[$bits(rs1_ex)-1:0], $sformatf("rs1_ex %s", when_));
      e = v(k, 6); eq(rs2_ex, e[$bits(rs2_ex)-1:0], $sformatf("rs2_ex %s", when_));
      e = v(k, 7); eq(rd_ex, e[$bits(rd_ex)-1:0], $sformatf("rd_ex %s", when_));
      e = v(k, 8); eq(alu_op_ex, e[$bits(alu_op_ex)-1:0], $sformatf("alu_op_ex %s", when_));
      e = v(k, 9); eq(alu_src_b_ex, e[$bits(alu_src_b_ex)-1:0], $sformatf("alu_src_b_ex %s", when_));
      e = v(k, 10); eq(res_sel_ex, e[$bits(res_sel_ex)-1:0], $sformatf("res_sel_ex %s", when_));
      e = v(k, 11); eq(mul_op_ex, e[$bits(mul_op_ex)-1:0], $sformatf("mul_op_ex %s", when_));
      e = v(k, 12); eq(div_op_ex, e[$bits(div_op_ex)-1:0], $sformatf("div_op_ex %s", when_));
      e = v(k, 13); eq(br_type_ex, e[$bits(br_type_ex)-1:0], $sformatf("br_type_ex %s", when_));
      e = v(k, 14); eq(is_branch_ex, e[$bits(is_branch_ex)-1:0], $sformatf("is_branch_ex %s", when_));
      e = v(k, 15); eq(is_jal_ex, e[$bits(is_jal_ex)-1:0], $sformatf("is_jal_ex %s", when_));
      e = v(k, 16); eq(is_jalr_ex, e[$bits(is_jalr_ex)-1:0], $sformatf("is_jalr_ex %s", when_));
      e = v(k, 17); eq(mem_read_ex, e[$bits(mem_read_ex)-1:0], $sformatf("mem_read_ex %s", when_));
      e = v(k, 18); eq(mem_write_ex, e[$bits(mem_write_ex)-1:0], $sformatf("mem_write_ex %s", when_));
      e = v(k, 19); eq(mem_size_ex, e[$bits(mem_size_ex)-1:0], $sformatf("mem_size_ex %s", when_));
      e = v(k, 20); eq(mem_unsigned_ex, e[$bits(mem_unsigned_ex)-1:0], $sformatf("mem_unsigned_ex %s", when_));
      e = v(k, 21); eq(reg_write_ex, e[$bits(reg_write_ex)-1:0], $sformatf("reg_write_ex %s", when_));
      e = v(k, 22); eq(wb_sel_ex, e[$bits(wb_sel_ex)-1:0], $sformatf("wb_sel_ex %s", when_));
      e = v(k, 23); eq(uses_rs1_ex, e[$bits(uses_rs1_ex)-1:0], $sformatf("uses_rs1_ex %s", when_));
      e = v(k, 24); eq(uses_rs2_ex, e[$bits(uses_rs2_ex)-1:0], $sformatf("uses_rs2_ex %s", when_));
      e = v(k, 25); eq(event_ex, e[$bits(event_ex)-1:0], $sformatf("event_ex %s", when_));
    end
  endtask
  integer n;
  initial begin
    #1 rst_n = 0; idex_en = 0; idex_flush = 0; valid_id = 0; pc_id = 0; pc_plus4_id = 0; rs1_data = 0; rs2_data = 0; imm = 0; rs1 = 0; rs2 = 0; rd = 0; alu_op = 0; alu_src_b = 0; res_sel = 0; mul_op = 0; div_op = 0; br_type = 0; is_branch = 0; is_jal = 0; is_jalr = 0; mem_read = 0; mem_write = 0; mem_size = 0; mem_unsigned = 0; reg_write = 0; wb_sel = 0; uses_rs1 = 0; uses_rs2 = 0; event_id = 0; #1;   // start from known inputs
    idex_en = 1; idex_flush = 0; valid_id = 1; do_reset;
    rst_n = 0; tick; settle; eq(valid_ex, 0, "valid_ex during reset"); tick; rst_n = 1;
    drive(1); tick;
    for (n = 2; n < 14; n = n + 1) begin drive(n); look(n - 1, "after capture"); tick; end
    idex_en = 0; drive(20); look(13, "while held"); tick; look(13, "after one held cycle"); tick; look(13, "after two held cycles");
    idex_en = 1; tick; look(20, "after the hold ends"); tick;
    idex_flush = 1; drive(21); tick; settle; eq(valid_ex, 0, "valid_ex after a flush"); idex_flush = 0;
    drive(22); tick; look(22, "after the bubble"); tick;
    valid_id = 0; tick; settle; eq(valid_ex, 0, "valid_ex for an invalid instruction");
    verdict("PIPE-01b"); $finish;
  end
endmodule
