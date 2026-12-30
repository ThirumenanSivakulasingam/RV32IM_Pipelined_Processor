// mem_wb.v - MEM/WB pipeline register
// Priority: reset, then flush, then enable. A flush only needs to clear valid_wb,
// because writeback_stage ignores every other field when valid_wb is 0.

module mem_wb (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        memwb_en,        // 0 = hold
    input  wire        memwb_flush,     // 1 = insert a bubble
    // from MEM
    input  wire        valid_mem,
    input  wire [31:0] load_data,
    input  wire [31:0] ex_result_mem,
    input  wire [31:0] pc_plus4_mem,
    input  wire [4:0]  rd_mem,
    input  wire        reg_write_mem,
    input  wire [1:0]  wb_sel_mem,
    input  wire [2:0]  event_mem,
    // to WB
    output reg         valid_wb,
    output reg  [31:0] load_data_wb,
    output reg  [31:0] ex_result_wb,
    output reg  [31:0] pc_plus4_wb,
    output reg  [4:0]  rd_wb,
    output reg         reg_write_memwb, // not gated yet, see writeback_stage
    output reg  [1:0]  wb_sel_wb,
    output reg  [2:0]  event_wb
);

    always @(posedge clk) begin
        if (!rst_n) begin
            valid_wb        <= 1'b0;
            load_data_wb    <= 32'd0;
            ex_result_wb    <= 32'd0;
            pc_plus4_wb     <= 32'd0;
            rd_wb           <= 5'd0;
            reg_write_memwb <= 1'b0;
            wb_sel_wb       <= 2'b00;
            event_wb        <= 3'd0;
        end else if (memwb_flush) begin
            valid_wb        <= 1'b0;
            reg_write_memwb <= 1'b0;
            event_wb        <= 3'd0;
        end else if (memwb_en) begin
            valid_wb        <= valid_mem;
            load_data_wb    <= load_data;
            ex_result_wb    <= ex_result_mem;
            pc_plus4_wb     <= pc_plus4_mem;
            rd_wb           <= rd_mem;
            reg_write_memwb <= reg_write_mem;
            wb_sel_wb       <= wb_sel_mem;
            event_wb        <= event_mem;
        end
    end

endmodule
