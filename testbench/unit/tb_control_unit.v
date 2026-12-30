`timescale 1ns/1ps
// Self-checking testbench for control_unit, made by the RV32IM build board
module tb_control_unit;
  reg  [6:0] opcode;
  reg  [2:0] funct3;
  reg  [6:0] funct7;
  reg  [4:0] rs2;
  wire [3:0] alu_op;
  wire alu_src_b;
  wire [1:0] res_sel;
  wire [1:0] mul_op;
  wire [1:0] div_op;
  wire [2:0] br_type;
  wire is_branch;
  wire is_jal;
  wire is_jalr;
  wire mem_read;
  wire mem_write;
  wire [1:0] mem_size;
  wire mem_unsigned;
  wire reg_write;
  wire [1:0] wb_sel;
  wire uses_rs1;
  wire uses_rs2;
  wire jalr_sel;
  wire [2:0] event_id;

  control_unit dut (
    .opcode(opcode),
    .funct3(funct3),
    .funct7(funct7),
    .rs2(rs2),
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
    .event_id(event_id)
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

  // compare one group of controls; x in the expected value means "don't care"
  task ck(input [26:0] e, input string name);
    begin
      if (^e[26 +: 1] !== 1'bx) eq(reg_write, e[26 +: 1], $sformatf("reg_write for %s", name));
      if (^e[25 +: 1] !== 1'bx) eq(alu_src_b, e[25 +: 1], $sformatf("alu_src_b for %s", name));
      if (^e[21 +: 4] !== 1'bx) eq(alu_op, e[21 +: 4], $sformatf("alu_op for %s", name));
      if (^e[19 +: 2] !== 1'bx) eq(res_sel, e[19 +: 2], $sformatf("res_sel for %s", name));
      if (^e[18 +: 1] !== 1'bx) eq(mem_read, e[18 +: 1], $sformatf("mem_read for %s", name));
      if (^e[17 +: 1] !== 1'bx) eq(mem_write, e[17 +: 1], $sformatf("mem_write for %s", name));
      if (^e[15 +: 2] !== 1'bx) eq(mem_size, e[15 +: 2], $sformatf("mem_size for %s", name));
      if (^e[14 +: 1] !== 1'bx) eq(mem_unsigned, e[14 +: 1], $sformatf("mem_unsigned for %s", name));
      if (^e[12 +: 2] !== 1'bx) eq(wb_sel, e[12 +: 2], $sformatf("wb_sel for %s", name));
      if (^e[11 +: 1] !== 1'bx) eq(is_branch, e[11 +: 1], $sformatf("is_branch for %s", name));
      if (^e[10 +: 1] !== 1'bx) eq(is_jal, e[10 +: 1], $sformatf("is_jal for %s", name));
      if (^e[9 +: 1] !== 1'bx) eq(is_jalr, e[9 +: 1], $sformatf("is_jalr for %s", name));
      if (^e[7 +: 2] !== 1'bx) eq(mul_op, e[7 +: 2], $sformatf("mul_op for %s", name));
      if (^e[5 +: 2] !== 1'bx) eq(div_op, e[5 +: 2], $sformatf("div_op for %s", name));
      if (^e[2 +: 3] !== 1'bx) eq(br_type, e[2 +: 3], $sformatf("br_type for %s", name));
      if (^e[1 +: 1] !== 1'bx) eq(uses_rs1, e[1 +: 1], $sformatf("uses_rs1 for %s", name));
      if (^e[0 +: 1] !== 1'bx) eq(uses_rs2, e[0 +: 1], $sformatf("uses_rs2 for %s", name));
    end
  endtask
  task set(input [31:0] i); begin opcode = i[6:0]; funct3 = i[14:12]; funct7 = i[31:25]; rs2 = i[24:20]; #5; end endtask
  task quiet(input string name); eq({reg_write, mem_read, mem_write, is_branch, is_jal, is_jalr}, 0, $sformatf("{reg_write, mem_read, mem_write, is_branch, is_jal, is_jalr} for %s", name)); endtask
  task illegal(input [31:0] i); begin set(i); quiet($sformatf("illegal word %h", i)); end endtask
  reg [2:0] ev_call, ev_break;
  initial begin
    #1 opcode = 0; funct3 = 0; funct7 = 0; rs2 = 0; #1;   // start from known inputs
    set(32'h7302B3); ck({1'd1,1'd0,4'd0,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "ADD");
    set(32'h407302B3); ck({1'd1,1'd0,4'd1,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SUB");
    set(32'h7312B3); ck({1'd1,1'd0,4'd5,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SLL");
    set(32'h7322B3); ck({1'd1,1'd0,4'd8,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SLT");
    set(32'h7332B3); ck({1'd1,1'd0,4'd9,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SLTU");
    set(32'h7342B3); ck({1'd1,1'd0,4'd4,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "XOR");
    set(32'h7352B3); ck({1'd1,1'd0,4'd6,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SRL");
    set(32'h407352B3); ck({1'd1,1'd0,4'd7,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SRA");
    set(32'h7362B3); ck({1'd1,1'd0,4'd3,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "OR");
    set(32'h7372B3); ck({1'd1,1'd0,4'd2,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "AND");
    set(32'h27302B3); ck({1'd1,1'bx,4'bxxxx,2'd1,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'd0,2'bxx,3'bxxx,1'd1,1'd1}, "MUL");
    set(32'h27312B3); ck({1'd1,1'bx,4'bxxxx,2'd1,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'd1,2'bxx,3'bxxx,1'd1,1'd1}, "MULH");
    set(32'h27322B3); ck({1'd1,1'bx,4'bxxxx,2'd1,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'd2,2'bxx,3'bxxx,1'd1,1'd1}, "MULHSU");
    set(32'h27332B3); ck({1'd1,1'bx,4'bxxxx,2'd1,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'd3,2'bxx,3'bxxx,1'd1,1'd1}, "MULHU");
    set(32'h27342B3); ck({1'd1,1'bx,4'bxxxx,2'd2,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'd0,3'bxxx,1'd1,1'd1}, "DIV");
    set(32'h27352B3); ck({1'd1,1'bx,4'bxxxx,2'd2,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'd1,3'bxxx,1'd1,1'd1}, "DIVU");
    set(32'h27362B3); ck({1'd1,1'bx,4'bxxxx,2'd2,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'd2,3'bxxx,1'd1,1'd1}, "REM");
    set(32'h27372B3); ck({1'd1,1'bx,4'bxxxx,2'd2,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'd3,3'bxxx,1'd1,1'd1}, "REMU");
    set(32'h730293); ck({1'd1,1'd1,4'd0,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "ADDI");
    set(32'h732293); ck({1'd1,1'd1,4'd8,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "SLTI");
    set(32'h733293); ck({1'd1,1'd1,4'd9,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "SLTIU");
    set(32'h734293); ck({1'd1,1'd1,4'd4,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "XORI");
    set(32'h736293); ck({1'd1,1'd1,4'd3,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "ORI");
    set(32'h737293); ck({1'd1,1'd1,4'd2,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "ANDI");
    set(32'h731293); ck({1'd1,1'd1,4'd5,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "SLLI");
    set(32'h735293); ck({1'd1,1'd1,4'd6,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "SRLI");
    set(32'h40735293); ck({1'd1,1'd1,4'd7,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "SRAI");
    set(32'h730283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd0,1'd0,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LB");
    set(32'h731283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd1,1'd0,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LH");
    set(32'h732283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd2,1'bx,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LW");
    set(32'h734283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd0,1'd1,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LBU");
    set(32'h735283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd1,1'd1,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LHU");
    set(32'h5303A3); ck({1'd0,1'd1,4'd0,2'd0,1'd0,1'd1,2'd0,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SB");
    set(32'h5313A3); ck({1'd0,1'd1,4'd0,2'd0,1'd0,1'd1,2'd1,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SH");
    set(32'h5323A3); ck({1'd0,1'd1,4'd0,2'd0,1'd0,1'd1,2'd2,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SW");
    set(32'h628463); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd1,1'd0,1'd0,2'bxx,2'bxx,3'd0,1'd1,1'd1}, "BEQ");
    set(32'h629463); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd1,1'd0,1'd0,2'bxx,2'bxx,3'd1,1'd1,1'd1}, "BNE");
    set(32'h62C463); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd1,1'd0,1'd0,2'bxx,2'bxx,3'd4,1'd1,1'd1}, "BLT");
    set(32'h62D463); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd1,1'd0,1'd0,2'bxx,2'bxx,3'd5,1'd1,1'd1}, "BGE");
    set(32'h62E463); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd1,1'd0,1'd0,2'bxx,2'bxx,3'd6,1'd1,1'd1}, "BLTU");
    set(32'h62F463); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd1,1'd0,1'd0,2'bxx,2'bxx,3'd7,1'd1,1'd1}, "BGEU");
    set(32'h8002EF); ck({1'd1,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'd2,1'd0,1'd1,1'd0,2'bxx,2'bxx,3'bxxx,1'd0,1'd0}, "JAL");
    set(32'h8302E7); ck({1'd1,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'd2,1'd0,1'd0,1'd1,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "JALR");
    set(32'h82B7); ck({1'd1,1'd1,4'd10,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd0,1'd0}, "LUI");
    set(32'h8297); ck({1'd1,1'bx,4'bxxxx,2'd3,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd0,1'd0}, "AUIPC");
    set(32'hFF0000F); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'bx,1'bx}, "FENCE");
    set(32'h73); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'bx,1'bx}, "ECALL");
    set(32'h100073); ck({1'd0,1'bx,4'bxxxx,2'bxx,1'd0,1'd0,2'bxx,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'bx,1'bx}, "EBREAK");
    verdict("DEC-01");
    set(32'h7302B3); ck({1'd1,1'd0,4'd0,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "ADD");
    set(32'h407302B3); ck({1'd1,1'd0,4'd1,2'd0,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SUB");
    set(32'h27302B3); ck({1'd1,1'bx,4'bxxxx,2'd1,1'd0,1'd0,2'bxx,1'bx,2'd0,1'd0,1'd0,1'd0,2'd0,2'bxx,3'bxxx,1'd1,1'd1}, "MUL");
    verdict("DEC-02");
    set(32'h730283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd0,1'd0,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LB");
    set(32'h731283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd1,1'd0,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LH");
    set(32'h732283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd2,1'bx,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LW");
    set(32'h734283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd0,1'd1,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LBU");
    set(32'h735283); ck({1'd1,1'd1,4'd0,2'd0,1'd1,1'd0,2'd1,1'd1,2'd1,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd0}, "LHU");
    set(32'h5303A3); ck({1'd0,1'd1,4'd0,2'd0,1'd0,1'd1,2'd0,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SB");
    set(32'h5313A3); ck({1'd0,1'd1,4'd0,2'd0,1'd0,1'd1,2'd1,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SH");
    set(32'h5323A3); ck({1'd0,1'd1,4'd0,2'd0,1'd0,1'd1,2'd2,1'bx,2'bxx,1'd0,1'd0,1'd0,2'bxx,2'bxx,3'bxxx,1'd1,1'd1}, "SW");
    verdict("DEC-03");
    set(32'h73); quiet("ECALL"); ev_call = event_id; set(32'h100073); quiet("EBREAK"); ev_break = event_id; eq(ev_call !== ev_break, 1, "event_id differs for ECALL and EBREAK"); eq(^{ev_call, ev_break} === 1'bx, 0, "event_id unknown");
    verdict("DEC-04");
    illegal(32'h0);
    illegal(32'h7F);
    illegal(32'h207302B3);
    illegal(32'h407312B3);
    illegal(32'h47302B3);
    illegal(32'h67302B3);
    illegal(32'h733283);
    illegal(32'h736283);
    illegal(32'h737283);
    illegal(32'h5333A3);
    illegal(32'h5373A3);
    illegal(32'h62A463);
    illegal(32'h62B463);
    illegal(32'h40731293);
    illegal(32'h2735293);
    illegal(32'h8322E7);
    illegal(32'h300312F3);
    illegal(32'hB);
    verdict("DEC-05"); $finish;
  end
endmodule
