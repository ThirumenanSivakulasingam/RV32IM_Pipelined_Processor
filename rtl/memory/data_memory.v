// data_memory.v - simulated RAM, one 128-bit line per entry
// Clocked read: ram_rdata is valid in the cycle after ram_en.
// Default size: 4096 lines x 16 bytes = 64 KiB. Higher addresses wrap around.

module data_memory #(
    parameter LINES     = 4096,       // must be a power of two
    parameter INIT_FILE = "none"      // optional hex file, one 128-bit line per row
) (
    input  wire         clk,
    input  wire         ram_en,
    input  wire         ram_we,
    input  wire [31:0]  ram_addr,     // byte address, low four bits ignored
    input  wire [127:0] ram_wdata,
    output reg  [127:0] ram_rdata
);

    localparam IDX = $clog2(LINES);

    reg [127:0] lines [0:LINES-1];
    wire [IDX-1:0] index = ram_addr[4 +: IDX];

    integer i;
    initial begin
        for (i = 0; i < LINES; i = i + 1)
            lines[i] = 128'd0;
        if (INIT_FILE != "none")
            $readmemh(INIT_FILE, lines);
    end

    always @(posedge clk) begin
        if (ram_en) begin
            if (ram_we)
                lines[index] <= ram_wdata;
            else
                ram_rdata <= lines[index];
        end
    end

endmodule
