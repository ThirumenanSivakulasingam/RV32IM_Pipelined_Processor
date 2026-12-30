// load_store_unit.v - turns byte, half and word accesses into word accesses
// Combinational. Little-endian: byte 0 is bits 7:0.

module load_store_unit (
    // from EX/MEM
    input  wire        valid_mem,
    input  wire [31:0] mem_addr,
    input  wire [31:0] store_data,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [1:0]  mem_size,       // 00 byte, 01 half, 10 word
    input  wire        mem_unsigned,   // 1 = LBU, LHU
    // from D-cache
    input  wire [31:0] dc_rdata,
    input  wire        dc_ready,
    // to D-cache
    output wire [31:0] dc_addr,
    output reg  [31:0] dc_wdata,
    output reg  [3:0]  dc_be,
    output wire        dc_we,
    output wire        dc_re,
    output wire        dc_valid,
    // to the pipeline
    output reg  [31:0] load_data,
    output wire        lsu_done,
    output wire        mem_misaligned
);

    localparam BYTE = 2'b00;
    localparam HALF = 2'b01;
    localparam WORD = 2'b10;

    wire [1:0] offset = mem_addr[1:0];
    wire       active = valid_mem && (mem_read || mem_write);

    // Alignment check: a half needs an even address, a word a multiple of 4.
    assign mem_misaligned = active &&
                            (((mem_size == HALF) && offset[0]) ||
                             ((mem_size == WORD) && (offset != 2'b00)));

    // Request to the cache. A misaligned access sends nothing.
    assign dc_valid = active && !mem_misaligned;
    assign dc_re    = dc_valid && mem_read;
    assign dc_we    = dc_valid && mem_write;
    assign dc_addr  = {mem_addr[31:2], 2'b00};

    assign lsu_done = !dc_valid || dc_ready;

    // Stores: copy the data to every lane and let dc_be pick the right ones.
    always @(*) begin
        case (mem_size)
            BYTE: begin
                dc_wdata = {4{store_data[7:0]}};
                dc_be    = 4'b0001 << offset;
            end
            HALF: begin
                dc_wdata = {2{store_data[15:0]}};
                dc_be    = offset[1] ? 4'b1100 : 4'b0011;
            end
            default: begin
                dc_wdata = store_data;
                dc_be    = 4'b1111;
            end
        endcase
    end

    // Loads: move the wanted byte or half down to bit 0, then extend it.
    wire [31:0] shifted   = dc_rdata >> {offset, 3'b000};
    wire        byte_sign = !mem_unsigned && shifted[7];
    wire        half_sign = !mem_unsigned && shifted[15];

    always @(*) begin
        case (mem_size)
            BYTE:    load_data = {{24{byte_sign}}, shifted[7:0]};
            HALF:    load_data = {{16{half_sign}}, shifted[15:0]};
            default: load_data = dc_rdata;
        endcase
    end

endmodule
