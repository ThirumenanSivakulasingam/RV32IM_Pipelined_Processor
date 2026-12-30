// dram_controller_model.v - makes memory slow on purpose
// The D-cache holds dmem_req and its address until dmem_ready, which is high for one cycle.
//   WAIT    : count the latency, then access the RAM in the last wait cycle
//   RESPOND : ram_rdata is now valid, so raise dmem_ready

module dram_controller_model #(
    parameter READ_LATENCY  = 6,      // wait cycles, at least 1
    parameter WRITE_LATENCY = 6
) (
    input  wire         clk,
    input  wire         rst_n,
    // D-cache side
    input  wire         dmem_req,
    input  wire         dmem_we,      // 1 = write-back, 0 = refill
    input  wire [31:0]  dmem_addr,
    input  wire [127:0] dmem_wdata,
    output wire [127:0] dmem_rdata,
    output wire         dmem_ready,
    // RAM side
    output wire         ram_en,
    output wire         ram_we,
    output wire [31:0]  ram_addr,
    output wire [127:0] ram_wdata,
    input  wire [127:0] ram_rdata
);

    localparam WAIT    = 1'b0;
    localparam RESPOND = 1'b1;

    reg        state;
    reg [15:0] count;

    wire [15:0] last      = dmem_we ? (WRITE_LATENCY - 1) : (READ_LATENCY - 1);
    wire        last_wait = (state == WAIT) && dmem_req && (count == last);

    always @(posedge clk) begin
        if (!rst_n) begin
            state <= WAIT;
            count <= 16'd0;
        end else if (state == RESPOND) begin
            state <= WAIT;
            count <= 16'd0;
        end else if (last_wait) begin
            state <= RESPOND;
            count <= 16'd0;
        end else if (dmem_req) begin
            count <= count + 16'd1;
        end else begin
            count <= 16'd0;
        end
    end

    assign ram_en     = last_wait;
    assign ram_we     = dmem_we;
    assign ram_addr   = {dmem_addr[31:4], 4'b0000};
    assign ram_wdata  = dmem_wdata;

    assign dmem_rdata = ram_rdata;
    assign dmem_ready = (state == RESPOND);

endmodule
