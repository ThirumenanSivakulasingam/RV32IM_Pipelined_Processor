// ex_mem.v - EX/MEM pipeline register. Priority: reset, flush, enable.

module ex_mem (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        exmem_en,
    input  wire        exmem_flush,
    input  wire        valid_ex,
    input  wire [31:0] ex_result,
    input  wire [31:0] store_data,
    input  wire [4:0]  rd_ex,
    input  wire [31:0] pc_plus4_ex,
    input  wire        mem_read_ex,
    input  wire        mem_write_ex,
    input  wire [1:0]  mem_size_ex,
    input  wire        mem_unsigned_ex,
    input  wire        reg_write_ex,
    input  wire [1:0]  wb_sel_ex,
    input  wire [2:0]  event_ex,
    output reg         valid_mem,
    output reg  [31:0] ex_result_mem,
    output reg  [31:0] store_data_mem,
    output reg  [4:0]  rd_mem,
    output reg  [31:0] pc_plus4_mem,
    output reg         mem_read_mem,
    output reg         mem_write_mem,
    output reg  [1:0]  mem_size_mem,
    output reg         mem_unsigned_mem,
    output reg         reg_write_mem,
    output reg  [1:0]  wb_sel_mem,
    output reg  [2:0]  event_mem,
    output wire [31:0] fwd_mem_data
);

    always @(posedge clk) begin
        if (!rst_n) begin
            valid_mem        <= 1'b0;
            ex_result_mem    <= 32'd0;
            store_data_mem   <= 32'd0;
            rd_mem           <= 5'd0;
            pc_plus4_mem     <= 32'd0;
            mem_read_mem     <= 1'd0;
            mem_write_mem    <= 1'd0;
            mem_size_mem     <= 2'd0;
            mem_unsigned_mem <= 1'd0;
            reg_write_mem    <= 1'd0;
            wb_sel_mem       <= 2'd0;
            event_mem        <= 3'd0;
        end else if (exmem_flush) begin
            // a bubble: not valid, and nothing that could cause a side effect
            valid_mem        <= 1'b0;
            mem_read_mem     <= 1'd0;
            mem_write_mem    <= 1'd0;
            reg_write_mem    <= 1'd0;
            event_mem        <= 3'd0;
        end else if (exmem_en) begin
            valid_mem        <= valid_ex;
            ex_result_mem    <= ex_result;
            store_data_mem   <= store_data;
            rd_mem           <= rd_ex;
            pc_plus4_mem     <= pc_plus4_ex;
            mem_read_mem     <= mem_read_ex;
            mem_write_mem    <= mem_write_ex;
            mem_size_mem     <= mem_size_ex;
            mem_unsigned_mem <= mem_unsigned_ex;
            reg_write_mem    <= reg_write_ex;
            wb_sel_mem       <= wb_sel_ex;
            event_mem        <= event_ex;
        end
    end

    // Value offered to the forwarding muxes: the link address for JAL and JALR, else the result
    assign fwd_mem_data = (wb_sel_mem == 2'b10) ? pc_plus4_mem : ex_result_mem;

endmodule
