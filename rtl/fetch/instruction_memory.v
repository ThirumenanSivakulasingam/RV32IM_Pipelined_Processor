// instruction_memory.v - simulated program store
// Loads the assembler output (one 32-bit hex word per line) and returns 16-byte lines.

module instruction_memory #(
    parameter WORDS     = 4096,           // must be a power of two
    parameter LATENCY   = 4,              // wait cycles, at least 1
    parameter INIT_FILE = "program.hex"
) (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         imem_req,
    input  wire [31:0]  imem_addr,
    output reg  [127:0] imem_rdata,
    output reg          imem_ready        // high for one cycle per request
);

    localparam IDX = $clog2(WORDS);

    reg [31:0] mem [0:WORDS-1];
    reg [15:0] count;

    integer i;
    initial begin
        for (i = 0; i < WORDS; i = i + 1)
            mem[i] = 32'h0000_0013;       // NOP
        $readmemh(INIT_FILE, mem);        // a short file only gives a warning
    end

    // Index of the first word in the line
    wire [IDX-1:0] first = {imem_addr[IDX+1:4], 2'b00};

    always @(posedge clk) begin
        if (!rst_n) begin
            count      <= 16'd0;
            imem_ready <= 1'b0;
        end else if (imem_ready) begin
            count      <= 16'd0;
            imem_ready <= 1'b0;
        end else if (imem_req) begin
            if (count == LATENCY - 1) begin
                imem_rdata <= {mem[first + 3], mem[first + 2], mem[first + 1], mem[first]};
                imem_ready <= 1'b1;
            end else begin
                count <= count + 16'd1;
            end
        end else begin
            count <= 16'd0;
        end
    end

endmodule
