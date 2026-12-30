// forwarding_unit.v - finds the newest value for each source of the instruction in EX
// MEM is checked before WB, because the instruction in MEM is the younger producer.

module forwarding_unit (
    input  wire [4:0] rs1_ex,
    input  wire [4:0] rs2_ex,
    input  wire       uses_rs1_ex,
    input  wire       uses_rs2_ex,
    input  wire       valid_mem,
    input  wire [4:0] rd_mem,
    input  wire       reg_write_mem,
    input  wire       mem_read_mem,
    input  wire [4:0] rd_wb,
    input  wire       reg_write_wb,
    output reg  [1:0] fwdA_sel,       // 00 ID/EX, 01 EX/MEM, 10 WB
    output reg  [1:0] fwdB_sel
);

    // A load in MEM only has its address, so it cannot forward from there
    wire mem_ok = valid_mem && reg_write_mem && !mem_read_mem && (rd_mem != 5'd0);
    wire wb_ok  = reg_write_wb && (rd_wb != 5'd0);

    always @(*) begin
        fwdA_sel = 2'b00;
        if (uses_rs1_ex) begin
            if (mem_ok && (rd_mem == rs1_ex))
                fwdA_sel = 2'b01;
            else if (wb_ok && (rd_wb == rs1_ex))
                fwdA_sel = 2'b10;
        end

        fwdB_sel = 2'b00;
        if (uses_rs2_ex) begin
            if (mem_ok && (rd_mem == rs2_ex))
                fwdB_sel = 2'b01;
            else if (wb_ok && (rd_wb == rs2_ex))
                fwdB_sel = 2'b10;
        end
    end

endmodule
