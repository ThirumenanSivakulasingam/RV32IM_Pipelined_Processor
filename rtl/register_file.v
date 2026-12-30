// register_file.v
// RV32IM five-stage pipeline
// 32 x 32-bit registers, two read ports (ID), one write port (WB).
//   - x0 always reads 0 and is never written
//   - writes happen on the rising clock edge
//   - reads are combinational
//   - if WB writes the register ID is reading, ID gets the new value (bypass)

module register_file (
    input  wire        clk,
    input  wire        rst_n,         // active-low, synchronous
    // read side (ID stage)
    input  wire [4:0]  rs1,
    input  wire [4:0]  rs2,
    output wire [31:0] rs1_data,
    output wire [31:0] rs2_data,
    // write side (WB stage)
    input  wire [4:0]  rd_wb,
    input  wire [31:0] wb_data,
    input  wire        reg_write_wb
);

    reg [31:0] regs [0:31];
    integer i;

    // A write to x0 is ignored.
    wire write_en = reg_write_wb && (rd_wb != 5'd0);

    always @(posedge clk) begin
        if (!rst_n) begin
            for (i = 0; i < 32; i = i + 1)
                regs[i] <= 32'd0;
        end else if (write_en) begin
            regs[rd_wb] <= wb_data;
        end
    end

    // Read priority: x0 first, then the WB bypass, then the stored value.
    assign rs1_data = (rs1 == 5'd0)                ? 32'd0   :
                      (write_en && (rd_wb == rs1)) ? wb_data :
                                                     regs[rs1];

    assign rs2_data = (rs2 == 5'd0)                ? 32'd0   :
                      (write_en && (rd_wb == rs2)) ? wb_data :
                                                     regs[rs2];

endmodule
