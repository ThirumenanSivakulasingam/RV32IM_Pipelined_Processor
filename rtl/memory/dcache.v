// dcache.v - L1 data cache
// 4 KiB, 2-way, 16-byte lines, LRU, write-back, write-allocate, one miss at a time.
//
//   address:  31 ........ 11 | 10 ..... 4 | 3 2 | 1 0
//                  tag       |    set     | word| byte
//
// A hit answers in the same cycle. On a miss the pipeline holds the request while the
// FSM writes back the old line if it is dirty, then refills. The request then hits.

module dcache #(
    parameter SETS = 128              // must be a power of two
) (
    input  wire         clk,
    input  wire         rst_n,
    // LSU side
    input  wire [31:0]  dc_addr,
    input  wire [31:0]  dc_wdata,
    input  wire [3:0]   dc_be,
    input  wire         dc_we,
    input  wire         dc_re,        // not needed: a valid access that is not a write is a read
    input  wire         dc_valid,
    output wire [31:0]  dc_rdata,
    output wire         dc_ready,
    output wire         dc_hit,
    output wire         dcache_miss,  // stalls MEM and everything before it
    // memory side
    input  wire [127:0] dmem_rdata,
    input  wire         dmem_ready,
    output wire         dmem_req,
    output wire         dmem_we,
    output wire [31:0]  dmem_addr,
    output wire [127:0] dmem_wdata
);

    localparam IDX = $clog2(SETS);
    localparam TAG = 32 - IDX - 4;

    localparam IDLE       = 2'd0;
    localparam WRITE_BACK = 2'd1;
    localparam REFILL     = 2'd2;

    // ---------------- storage ----------------
    reg [127:0]    data0 [0:SETS-1];
    reg [127:0]    data1 [0:SETS-1];
    reg [TAG-1:0]  tag0  [0:SETS-1];
    reg [TAG-1:0]  tag1  [0:SETS-1];
    reg [SETS-1:0] valid0, valid1;
    reg [SETS-1:0] dirty0, dirty1;
    reg [SETS-1:0] lru;               // the way to replace next
    reg [1:0]      state;

    // ---------------- lookup ----------------
    wire [1:0]     word = dc_addr[3:2];
    wire [IDX-1:0] set  = dc_addr[4 +: IDX];
    wire [TAG-1:0] tag  = dc_addr[31 -: TAG];

    wire hit0 = valid0[set] && (tag0[set] == tag);
    wire hit1 = valid1[set] && (tag1[set] == tag);

    assign dc_hit      = dc_valid && (hit0 || hit1);
    assign dc_ready    = dc_hit && (state == IDLE);
    assign dcache_miss = dc_valid && !dc_ready;

    wire [127:0] hit_line = hit1 ? data1[set] : data0[set];
    assign dc_rdata = hit_line[{word, 5'b00000} +: 32];

    // The hit line with the enabled store bytes replaced
    reg [127:0] store_line;
    integer b;
    always @(*) begin
        store_line = hit_line;
        for (b = 0; b < 4; b = b + 1)
            if (dc_be[b])
                store_line[({word, 5'b00000} + 8*b) +: 8] = dc_wdata[8*b +: 8];
    end

    // ---------------- line to replace ----------------
    wire           victim       = lru[set];
    wire           victim_dirty = victim ? (valid1[set] && dirty1[set])
                                         : (valid0[set] && dirty0[set]);
    wire [TAG-1:0] victim_tag   = victim ? tag1[set]  : tag0[set];
    wire [127:0]   victim_line  = victim ? data1[set] : data0[set];

    assign dmem_req   = (state != IDLE);
    assign dmem_we    = (state == WRITE_BACK);
    assign dmem_addr  = (state == WRITE_BACK) ? {victim_tag, set, 4'b0000}
                                              : {tag, set, 4'b0000};
    assign dmem_wdata = victim_line;

    // ---------------- control ----------------
    always @(posedge clk) begin
        if (!rst_n) begin
            state  <= IDLE;
            valid0 <= {SETS{1'b0}};
            valid1 <= {SETS{1'b0}};
            dirty0 <= {SETS{1'b0}};
            dirty1 <= {SETS{1'b0}};
            lru    <= {SETS{1'b0}};
        end else begin
            case (state)
                IDLE: begin
                    if (dc_hit) begin
                        lru[set] <= hit0;          // used way 0, so replace way 1 next
                        if (dc_we && hit0) begin
                            data0[set]  <= store_line;
                            dirty0[set] <= 1'b1;
                        end
                        if (dc_we && hit1) begin
                            data1[set]  <= store_line;
                            dirty1[set] <= 1'b1;
                        end
                    end else if (dc_valid) begin
                        state <= victim_dirty ? WRITE_BACK : REFILL;
                    end
                end

                WRITE_BACK: begin
                    if (dmem_ready)
                        state <= REFILL;
                end

                REFILL: begin
                    if (dmem_ready) begin
                        if (victim) begin
                            data1[set]  <= dmem_rdata;
                            tag1[set]   <= tag;
                            valid1[set] <= 1'b1;
                            dirty1[set] <= 1'b0;
                        end else begin
                            data0[set]  <= dmem_rdata;
                            tag0[set]   <= tag;
                            valid0[set] <= 1'b1;
                            dirty0[set] <= 1'b0;
                        end
                        state <= IDLE;             // the held request now hits
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
