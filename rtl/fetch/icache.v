// icache.v - L1 instruction cache: 4 KiB, direct-mapped, 16-byte lines, read-only
//
//   address:  31 ........ 12 | 11 ..... 4 | 3 2 | 1 0
//                  tag       |    index   | word| 0
//
// The miss address is saved in miss_addr. If a branch redirects the PC during a miss, the
// old line still goes to its own place and instr stays invalid until the new PC hits.

module icache #(
    parameter LINES = 256             // must be a power of two
) (
    input  wire         clk,
    input  wire         rst_n,
    input  wire [31:0]  pc,
    input  wire [127:0] imem_rdata,
    input  wire         imem_ready,
    output wire [31:0]  instr,
    output wire         icache_hit,   // instr is valid
    output wire         icache_miss,  // fetch must wait
    output wire         imem_req,
    output wire [31:0]  imem_addr
);

    localparam IDX = $clog2(LINES);
    localparam TAG = 32 - IDX - 4;

    localparam IDLE   = 1'b0;
    localparam REFILL = 1'b1;

    reg [127:0]     data  [0:LINES-1];
    reg [TAG-1:0]   tags  [0:LINES-1];
    reg [LINES-1:0] valid;
    reg             state;
    reg [31:0]      miss_addr;

    wire [IDX-1:0] index = pc[4 +: IDX];
    wire [TAG-1:0] tag   = pc[31 -: TAG];
    wire [127:0]   line  = data[index];

    assign icache_hit  = valid[index] && (tags[index] == tag);
    assign icache_miss = !icache_hit;
    assign instr       = line[{pc[3:2], 5'b00000} +: 32];

    assign imem_req  = (state == REFILL);
    assign imem_addr = miss_addr;

    wire [IDX-1:0] fill_index = miss_addr[4 +: IDX];
    wire [TAG-1:0] fill_tag   = miss_addr[31 -: TAG];

    always @(posedge clk) begin
        if (!rst_n) begin
            state     <= IDLE;
            valid     <= {LINES{1'b0}};
            miss_addr <= 32'd0;
        end else if (state == IDLE) begin
            if (icache_miss) begin
                miss_addr <= {pc[31:4], 4'b0000};
                state     <= REFILL;
            end
        end else if (imem_ready) begin
            data[fill_index]  <= imem_rdata;
            tags[fill_index]  <= fill_tag;
            valid[fill_index] <= 1'b1;
            state             <= IDLE;
        end
    end

endmodule
