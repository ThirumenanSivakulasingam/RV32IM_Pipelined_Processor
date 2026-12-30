// if_id.v - IF/ID pipeline register. Priority: reset, flush, enable.

module if_id (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        ifid_en,
    input  wire        ifid_flush,
    input  wire        valid_if,
    input  wire [31:0] pc,
    input  wire [31:0] pc_plus4,
    input  wire [31:0] instr,
    output reg         valid_id,
    output reg  [31:0] pc_id,
    output reg  [31:0] pc_plus4_id,
    output reg  [31:0] instr_id
);

    localparam NOP = 32'h0000_0013;

    always @(posedge clk) begin
        if (!rst_n) begin
            valid_id    <= 1'b0;
            pc_id       <= 32'd0;
            pc_plus4_id <= 32'd0;
            instr_id    <= NOP;
        end else if (ifid_flush) begin
            valid_id    <= 1'b0;
            instr_id    <= NOP;
        end else if (ifid_en) begin
            valid_id    <= valid_if;
            pc_id       <= pc;
            pc_plus4_id <= pc_plus4;
            instr_id    <= instr;
        end
    end

endmodule
