// rv32im_core.v - the five-stage pipeline. This file only connects modules.
// The instruction memory, DRAM controller and data memory stay outside.
//
// Names: no suffix in IF and ID, then _ex, _mem and _wb.
// LIMITATION: ECALL, EBREAK and illegal instructions travel to WB as events, but nothing
// here stops the pipeline yet. The event rules are not defined yet.

module rv32im_core (
    input  wire         clk,
    input  wire         rst_n,
    // instruction memory
    output wire         imem_req,
    output wire [31:0]  imem_addr,
    input  wire [127:0] imem_rdata,
    input  wire         imem_ready,
    // data memory
    output wire         dmem_req,
    output wire         dmem_we,
    output wire [31:0]  dmem_addr,
    output wire [127:0] dmem_wdata,
    input  wire [127:0] dmem_rdata,
    input  wire         dmem_ready
);

    localparam EV_MISALIGNED = 3'd4;       // provisional event code

    // ---------------- flow control ----------------
    wire pc_en, ifid_en, ifid_flush, idex_en, idex_flush;
    wire exmem_en, exmem_flush, memwb_en, memwb_flush;
    wire load_use_stall, icache_miss, dcache_miss, md_busy;

    // ---------------- IF ----------------
    wire        valid_if;
    wire [31:0] pc, pc_plus4, instr;

    // ---------------- ID ----------------
    wire        valid_id;
    wire [31:0] pc_id, pc_plus4_id, instr_id;
    wire [4:0]  rs1, rs2, rd;
    wire [31:0] imm, rs1_data, rs2_data;
    wire [3:0]  alu_op;
    wire [1:0]  res_sel, mul_op, div_op, mem_size, wb_sel;
    wire [2:0]  br_type, event_id;
    wire        alu_src_b, is_branch, is_jal, is_jalr;
    wire        mem_read, mem_write, mem_unsigned, reg_write, uses_rs1, uses_rs2;

    // ---------------- EX ----------------
    wire        valid_ex;
    wire [31:0] pc_ex, pc_plus4_ex, rs1_data_ex, rs2_data_ex, imm_ex;
    wire [4:0]  rs1_ex, rs2_ex, rd_ex;
    wire [3:0]  alu_op_ex;
    wire [1:0]  res_sel_ex, mul_op_ex, div_op_ex, mem_size_ex, wb_sel_ex;
    wire [2:0]  br_type_ex, event_ex;
    wire        alu_src_b_ex, is_branch_ex, is_jal_ex, is_jalr_ex;
    wire        mem_read_ex, mem_write_ex, mem_unsigned_ex, reg_write_ex, uses_rs1_ex, uses_rs2_ex;
    wire [1:0]  fwdA_sel, fwdB_sel;
    wire [31:0] ex_result, store_data, br_target;
    wire        pc_src, mul_start, div_start, mul_done, div_done;

    // ---------------- MEM ----------------
    wire        valid_mem;
    wire [31:0] ex_result_mem, store_data_mem, pc_plus4_mem, fwd_mem_data, load_data;
    wire [4:0]  rd_mem;
    wire [1:0]  mem_size_mem, wb_sel_mem;
    wire [2:0]  event_mem;
    wire        mem_read_mem, mem_write_mem, mem_unsigned_mem, reg_write_mem;
    wire        lsu_done, mem_misaligned;
    wire [31:0] dc_addr, dc_wdata, dc_rdata;
    wire [3:0]  dc_be;
    wire        dc_we, dc_re, dc_valid, dc_ready, dc_hit;

    // ---------------- WB ----------------
    wire        valid_wb, reg_write_memwb, reg_write_wb;
    wire [31:0] load_data_wb, ex_result_wb, pc_plus4_wb, wb_data;
    wire [4:0]  rd_wb;
    wire [1:0]  wb_sel_wb;
    wire [2:0]  event_wb;

    // ================= IF =================
    fetch_stage u_fetch (
        .clk(clk), .rst_n(rst_n),
        .pc_en(pc_en), .pc_src(pc_src), .br_target(br_target),
        .imem_rdata(imem_rdata), .imem_ready(imem_ready),
        .valid_if(valid_if), .pc(pc), .pc_plus4(pc_plus4), .instr(instr),
        .icache_miss(icache_miss), .imem_req(imem_req), .imem_addr(imem_addr)
    );

    if_id u_if_id (
        .clk(clk), .rst_n(rst_n), .ifid_en(ifid_en), .ifid_flush(ifid_flush),
        .valid_if(valid_if), .pc(pc), .pc_plus4(pc_plus4), .instr(instr),
        .valid_id(valid_id), .pc_id(pc_id), .pc_plus4_id(pc_plus4_id), .instr_id(instr_id)
    );

    // ================= ID =================
    decode_stage u_decode (
        .instr_id(instr_id), .rs1(rs1), .rs2(rs2), .rd(rd), .imm(imm),
        .alu_op(alu_op), .alu_src_b(alu_src_b), .res_sel(res_sel), .mul_op(mul_op), .div_op(div_op),
        .br_type(br_type), .is_branch(is_branch), .is_jal(is_jal), .is_jalr(is_jalr),
        .mem_read(mem_read), .mem_write(mem_write), .mem_size(mem_size), .mem_unsigned(mem_unsigned),
        .reg_write(reg_write), .wb_sel(wb_sel), .uses_rs1(uses_rs1), .uses_rs2(uses_rs2),
        .event_id(event_id)
    );

    register_file u_regs (
        .clk(clk), .rst_n(rst_n), .rs1(rs1), .rs2(rs2), .rs1_data(rs1_data), .rs2_data(rs2_data),
        .rd_wb(rd_wb), .wb_data(wb_data), .reg_write_wb(reg_write_wb)
    );

    id_ex u_id_ex (
        .clk(clk), .rst_n(rst_n), .idex_en(idex_en), .idex_flush(idex_flush),
        .valid_id(valid_id), .pc_id(pc_id), .pc_plus4_id(pc_plus4_id),
        .rs1_data(rs1_data), .rs2_data(rs2_data), .imm(imm), .rs1(rs1), .rs2(rs2), .rd(rd),
        .alu_op(alu_op), .alu_src_b(alu_src_b), .res_sel(res_sel), .mul_op(mul_op), .div_op(div_op),
        .br_type(br_type), .is_branch(is_branch), .is_jal(is_jal), .is_jalr(is_jalr),
        .mem_read(mem_read), .mem_write(mem_write), .mem_size(mem_size), .mem_unsigned(mem_unsigned),
        .reg_write(reg_write), .wb_sel(wb_sel), .uses_rs1(uses_rs1), .uses_rs2(uses_rs2), .event_id(event_id),
        .valid_ex(valid_ex), .pc_ex(pc_ex), .pc_plus4_ex(pc_plus4_ex),
        .rs1_data_ex(rs1_data_ex), .rs2_data_ex(rs2_data_ex), .imm_ex(imm_ex),
        .rs1_ex(rs1_ex), .rs2_ex(rs2_ex), .rd_ex(rd_ex),
        .alu_op_ex(alu_op_ex), .alu_src_b_ex(alu_src_b_ex), .res_sel_ex(res_sel_ex),
        .mul_op_ex(mul_op_ex), .div_op_ex(div_op_ex), .br_type_ex(br_type_ex),
        .is_branch_ex(is_branch_ex), .is_jal_ex(is_jal_ex), .is_jalr_ex(is_jalr_ex),
        .mem_read_ex(mem_read_ex), .mem_write_ex(mem_write_ex), .mem_size_ex(mem_size_ex),
        .mem_unsigned_ex(mem_unsigned_ex), .reg_write_ex(reg_write_ex), .wb_sel_ex(wb_sel_ex),
        .uses_rs1_ex(uses_rs1_ex), .uses_rs2_ex(uses_rs2_ex), .event_ex(event_ex)
    );

    // ================= EX =================
    execute_stage u_execute (
        .clk(clk), .rst_n(rst_n), .valid_ex(valid_ex), .pc_ex(pc_ex),
        .rs1_data_ex(rs1_data_ex), .rs2_data_ex(rs2_data_ex), .imm_ex(imm_ex),
        .alu_op_ex(alu_op_ex), .alu_src_b_ex(alu_src_b_ex), .res_sel_ex(res_sel_ex),
        .mul_op_ex(mul_op_ex), .div_op_ex(div_op_ex), .br_type_ex(br_type_ex),
        .is_branch_ex(is_branch_ex), .is_jal_ex(is_jal_ex), .is_jalr_ex(is_jalr_ex),
        .fwdA_sel(fwdA_sel), .fwdB_sel(fwdB_sel), .fwd_mem_data(fwd_mem_data), .wb_data(wb_data),
        .mul_start(mul_start), .div_start(div_start),
        .ex_result(ex_result), .store_data(store_data), .br_target(br_target), .pc_src(pc_src),
        .mul_done(mul_done), .div_done(div_done)
    );

    ex_mem u_ex_mem (
        .clk(clk), .rst_n(rst_n), .exmem_en(exmem_en), .exmem_flush(exmem_flush),
        .valid_ex(valid_ex), .ex_result(ex_result), .store_data(store_data),
        .rd_ex(rd_ex), .pc_plus4_ex(pc_plus4_ex),
        .mem_read_ex(mem_read_ex), .mem_write_ex(mem_write_ex), .mem_size_ex(mem_size_ex),
        .mem_unsigned_ex(mem_unsigned_ex), .reg_write_ex(reg_write_ex), .wb_sel_ex(wb_sel_ex), .event_ex(event_ex),
        .valid_mem(valid_mem), .ex_result_mem(ex_result_mem), .store_data_mem(store_data_mem),
        .rd_mem(rd_mem), .pc_plus4_mem(pc_plus4_mem),
        .mem_read_mem(mem_read_mem), .mem_write_mem(mem_write_mem), .mem_size_mem(mem_size_mem),
        .mem_unsigned_mem(mem_unsigned_mem), .reg_write_mem(reg_write_mem), .wb_sel_mem(wb_sel_mem),
        .event_mem(event_mem), .fwd_mem_data(fwd_mem_data)
    );

    // ================= MEM =================
    load_store_unit u_lsu (
        .valid_mem(valid_mem), .mem_addr(ex_result_mem), .store_data(store_data_mem),
        .mem_read(mem_read_mem), .mem_write(mem_write_mem), .mem_size(mem_size_mem), .mem_unsigned(mem_unsigned_mem),
        .dc_rdata(dc_rdata), .dc_ready(dc_ready),
        .dc_addr(dc_addr), .dc_wdata(dc_wdata), .dc_be(dc_be), .dc_we(dc_we), .dc_re(dc_re), .dc_valid(dc_valid),
        .load_data(load_data), .lsu_done(lsu_done), .mem_misaligned(mem_misaligned)
    );

    dcache u_dcache (
        .clk(clk), .rst_n(rst_n),
        .dc_addr(dc_addr), .dc_wdata(dc_wdata), .dc_be(dc_be), .dc_we(dc_we), .dc_re(dc_re), .dc_valid(dc_valid),
        .dc_rdata(dc_rdata), .dc_ready(dc_ready), .dc_hit(dc_hit), .dcache_miss(dcache_miss),
        .dmem_rdata(dmem_rdata), .dmem_ready(dmem_ready),
        .dmem_req(dmem_req), .dmem_we(dmem_we), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata)
    );

    // A misaligned load must not write its register, and it reports an event
    mem_wb u_mem_wb (
        .clk(clk), .rst_n(rst_n), .memwb_en(memwb_en), .memwb_flush(memwb_flush),
        .valid_mem(valid_mem), .load_data(load_data), .ex_result_mem(ex_result_mem), .pc_plus4_mem(pc_plus4_mem),
        .rd_mem(rd_mem), .reg_write_mem(reg_write_mem && !mem_misaligned), .wb_sel_mem(wb_sel_mem),
        .event_mem(mem_misaligned ? EV_MISALIGNED : event_mem),
        .valid_wb(valid_wb), .load_data_wb(load_data_wb), .ex_result_wb(ex_result_wb), .pc_plus4_wb(pc_plus4_wb),
        .rd_wb(rd_wb), .reg_write_memwb(reg_write_memwb), .wb_sel_wb(wb_sel_wb), .event_wb(event_wb)
    );

    // ================= WB =================
    writeback_stage u_writeback (
        .valid_wb(valid_wb), .reg_write_memwb(reg_write_memwb), .rd_wb(rd_wb), .wb_sel_wb(wb_sel_wb),
        .ex_result_wb(ex_result_wb), .load_data_wb(load_data_wb), .pc_plus4_wb(pc_plus4_wb),
        .wb_data(wb_data), .reg_write_wb(reg_write_wb)
    );

    // ================= hazards =================
    forwarding_unit u_forward (
        .rs1_ex(rs1_ex), .rs2_ex(rs2_ex), .uses_rs1_ex(uses_rs1_ex), .uses_rs2_ex(uses_rs2_ex),
        .valid_mem(valid_mem), .rd_mem(rd_mem), .reg_write_mem(reg_write_mem), .mem_read_mem(mem_read_mem),
        .rd_wb(rd_wb), .reg_write_wb(reg_write_wb),
        .fwdA_sel(fwdA_sel), .fwdB_sel(fwdB_sel)
    );

    load_use_detector u_load_use (
        .valid_id(valid_id), .rs1(rs1), .rs2(rs2), .uses_rs1(uses_rs1), .uses_rs2(uses_rs2),
        .valid_ex(valid_ex), .mem_read_ex(mem_read_ex), .rd_ex(rd_ex),
        .load_use_stall(load_use_stall)
    );

    pipeline_control u_pipe_ctrl (
        .clk(clk), .rst_n(rst_n), .valid_ex(valid_ex), .res_sel_ex(res_sel_ex),
        .mul_done(mul_done), .div_done(div_done), .exmem_en(exmem_en),
        .mul_start(mul_start), .div_start(div_start), .md_busy(md_busy)
    );

    hazard_unit u_hazard (
        .load_use_stall(load_use_stall), .pc_src(pc_src),
        .icache_miss(icache_miss), .dcache_miss(dcache_miss), .md_busy(md_busy),
        .pc_en(pc_en), .ifid_en(ifid_en), .ifid_flush(ifid_flush),
        .idex_en(idex_en), .idex_flush(idex_flush),
        .exmem_en(exmem_en), .exmem_flush(exmem_flush),
        .memwb_en(memwb_en), .memwb_flush(memwb_flush)
    );

endmodule
