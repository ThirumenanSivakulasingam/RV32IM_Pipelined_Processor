// id_ex.v - ID/EX pipeline register. Priority: reset, flush, enable.

module id_ex (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        idex_en,
    input  wire        idex_flush,
    input  wire        valid_id,
    input  wire [31:0] pc_id,
    input  wire [31:0] pc_plus4_id,
    input  wire [31:0] rs1_data,
    input  wire [31:0] rs2_data,
    input  wire [31:0] imm,
    input  wire [4:0]  rs1,
    input  wire [4:0]  rs2,
    input  wire [4:0]  rd,
    input  wire [3:0]  alu_op,
    input  wire        alu_src_b,
    input  wire [1:0]  res_sel,
    input  wire [1:0]  mul_op,
    input  wire [1:0]  div_op,
    input  wire [2:0]  br_type,
    input  wire        is_branch,
    input  wire        is_jal,
    input  wire        is_jalr,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [1:0]  mem_size,
    input  wire        mem_unsigned,
    input  wire        reg_write,
    input  wire [1:0]  wb_sel,
    input  wire        uses_rs1,
    input  wire        uses_rs2,
    input  wire [2:0]  event_id,
    output reg         valid_ex,
    output reg  [31:0] pc_ex,
    output reg  [31:0] pc_plus4_ex,
    output reg  [31:0] rs1_data_ex,
    output reg  [31:0] rs2_data_ex,
    output reg  [31:0] imm_ex,
    output reg  [4:0]  rs1_ex,
    output reg  [4:0]  rs2_ex,
    output reg  [4:0]  rd_ex,
    output reg  [3:0]  alu_op_ex,
    output reg         alu_src_b_ex,
    output reg  [1:0]  res_sel_ex,
    output reg  [1:0]  mul_op_ex,
    output reg  [1:0]  div_op_ex,
    output reg  [2:0]  br_type_ex,
    output reg         is_branch_ex,
    output reg         is_jal_ex,
    output reg         is_jalr_ex,
    output reg         mem_read_ex,
    output reg         mem_write_ex,
    output reg  [1:0]  mem_size_ex,
    output reg         mem_unsigned_ex,
    output reg         reg_write_ex,
    output reg  [1:0]  wb_sel_ex,
    output reg         uses_rs1_ex,
    output reg         uses_rs2_ex,
    output reg  [2:0]  event_ex
);

    always @(posedge clk) begin
        if (!rst_n) begin
            valid_ex        <= 1'b0;
            pc_ex           <= 32'd0;
            pc_plus4_ex     <= 32'd0;
            rs1_data_ex     <= 32'd0;
            rs2_data_ex     <= 32'd0;
            imm_ex          <= 32'd0;
            rs1_ex          <= 5'd0;
            rs2_ex          <= 5'd0;
            rd_ex           <= 5'd0;
            alu_op_ex       <= 4'd0;
            alu_src_b_ex    <= 1'd0;
            res_sel_ex      <= 2'd0;
            mul_op_ex       <= 2'd0;
            div_op_ex       <= 2'd0;
            br_type_ex      <= 3'd0;
            is_branch_ex    <= 1'd0;
            is_jal_ex       <= 1'd0;
            is_jalr_ex      <= 1'd0;
            mem_read_ex     <= 1'd0;
            mem_write_ex    <= 1'd0;
            mem_size_ex     <= 2'd0;
            mem_unsigned_ex <= 1'd0;
            reg_write_ex    <= 1'd0;
            wb_sel_ex       <= 2'd0;
            uses_rs1_ex     <= 1'd0;
            uses_rs2_ex     <= 1'd0;
            event_ex        <= 3'd0;
        end else if (idex_flush) begin
            // a bubble: not valid, and nothing that could cause a side effect
            valid_ex        <= 1'b0;
            is_branch_ex    <= 1'd0;
            is_jal_ex       <= 1'd0;
            is_jalr_ex      <= 1'd0;
            mem_read_ex     <= 1'd0;
            mem_write_ex    <= 1'd0;
            reg_write_ex    <= 1'd0;
            event_ex        <= 3'd0;
        end else if (idex_en) begin
            valid_ex        <= valid_id;
            pc_ex           <= pc_id;
            pc_plus4_ex     <= pc_plus4_id;
            rs1_data_ex     <= rs1_data;
            rs2_data_ex     <= rs2_data;
            imm_ex          <= imm;
            rs1_ex          <= rs1;
            rs2_ex          <= rs2;
            rd_ex           <= rd;
            alu_op_ex       <= alu_op;
            alu_src_b_ex    <= alu_src_b;
            res_sel_ex      <= res_sel;
            mul_op_ex       <= mul_op;
            div_op_ex       <= div_op;
            br_type_ex      <= br_type;
            is_branch_ex    <= is_branch;
            is_jal_ex       <= is_jal;
            is_jalr_ex      <= is_jalr;
            mem_read_ex     <= mem_read;
            mem_write_ex    <= mem_write;
            mem_size_ex     <= mem_size;
            mem_unsigned_ex <= mem_unsigned;
            reg_write_ex    <= reg_write;
            wb_sel_ex       <= wb_sel;
            uses_rs1_ex     <= uses_rs1;
            uses_rs2_ex     <= uses_rs2;
            event_ex        <= event_id;
        end
    end

endmodule
