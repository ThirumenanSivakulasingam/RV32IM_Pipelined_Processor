// writeback_stage.v - picks the value for rd and decides if it is really written
// Combinational. The register file and the forwarding unit both use these outputs.

module writeback_stage (
    input  wire        valid_wb,
    input  wire        reg_write_memwb,
    input  wire [4:0]  rd_wb,
    input  wire [1:0]  wb_sel_wb,
    input  wire [31:0] ex_result_wb,
    input  wire [31:0] load_data_wb,
    input  wire [31:0] pc_plus4_wb,
    output reg  [31:0] wb_data,
    output wire        reg_write_wb
);

    always @(*) begin
        case (wb_sel_wb)
            2'b00:   wb_data = ex_result_wb;   // ALU, MUL, DIV, AUIPC
            2'b01:   wb_data = load_data_wb;   // loads
            2'b10:   wb_data = pc_plus4_wb;    // JAL, JALR link
            default: wb_data = ex_result_wb;   // reserved code, safe value
        endcase
    end

    // Write only for a real instruction that writes a register other than x0.
    assign reg_write_wb = valid_wb && reg_write_memwb && (rd_wb != 5'd0);

endmodule
