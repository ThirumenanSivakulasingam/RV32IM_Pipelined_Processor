// retire_monitor.v - simulation only: reports each instruction as it leaves WB
// PROVISIONAL: the event codes are not final. This file stops on codes 1 to 4
// and treats 0 as "no event". Change LAST_STOP_EVENT when the codes are fixed.

module retire_monitor #(
    parameter LAST_STOP_EVENT = 4,
    parameter TRACE           = 0      // 1 prints one line per instruction
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        valid_wb,
    input  wire        memwb_en,       // 0 = held, so do not count it yet
    input  wire [4:0]  rd_wb,
    input  wire        reg_write_wb,
    input  wire [31:0] wb_data,
    input  wire [31:0] pc_plus4_wb,
    input  wire [2:0]  event_wb,
    output wire        retire_valid,
    output wire [31:0] retire_pc,
    output reg  [31:0] retire_count,
    output reg         halted
);

    assign retire_valid = valid_wb && memwb_en && !halted;
    assign retire_pc    = pc_plus4_wb - 32'd4;

    wire stop_event = (event_wb != 3'd0) && (event_wb <= LAST_STOP_EVENT);

    always @(posedge clk) begin
        if (!rst_n) begin
            retire_count <= 32'd0;
            halted       <= 1'b0;
        end else if (retire_valid) begin
            retire_count <= retire_count + 32'd1;
            if (stop_event)
                halted <= 1'b1;
            if (TRACE) begin
                if (reg_write_wb)
                    $display("pc=%h x%0d=%h", retire_pc, rd_wb, wb_data);
                else
                    $display("pc=%h", retire_pc);
            end
        end
    end

endmodule
