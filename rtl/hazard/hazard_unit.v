// hazard_unit.v - turns every reason to wait or redirect into enables and flushes
// The first matching case wins, from the oldest instruction (MEM) to the youngest (IF).

module hazard_unit (
    input  wire load_use_stall,
    input  wire pc_src,
    input  wire icache_miss,
    input  wire dcache_miss,
    input  wire md_busy,
    output reg  pc_en,
    output reg  ifid_en,
    output reg  ifid_flush,
    output reg  idex_en,
    output reg  idex_flush,
    output reg  exmem_en,
    output reg  exmem_flush,
    output reg  memwb_en,
    output reg  memwb_flush
);

    always @(*) begin
        // default: everything moves
        pc_en    = 1'b1;
        ifid_en  = 1'b1;   ifid_flush  = 1'b0;
        idex_en  = 1'b1;   idex_flush  = 1'b0;
        exmem_en = 1'b1;   exmem_flush = 1'b0;
        memwb_en = 1'b1;   memwb_flush = 1'b0;

        if (dcache_miss) begin
            // Hold everything. MEM/WB is held too, so EX keeps the value it forwards from WB.
            pc_en    = 1'b0;
            ifid_en  = 1'b0;
            idex_en  = 1'b0;
            exmem_en = 1'b0;
            memwb_en = 1'b0;
        end else if (md_busy) begin
            // EX waits for multiply or divide. MEM gets a bubble.
            pc_en       = 1'b0;
            ifid_en     = 1'b0;
            idex_en     = 1'b0;
            exmem_en    = 1'b0;
            exmem_flush = 1'b1;
        end else if (pc_src) begin
            // Taken branch or jump: remove the two younger instructions
            ifid_flush = 1'b1;
            idex_flush = 1'b1;
        end else if (load_use_stall) begin
            // One bubble between the load and the instruction that needs it
            pc_en      = 1'b0;
            ifid_en    = 1'b0;
            idex_flush = 1'b1;
        end else if (icache_miss) begin
            // Wait at this PC. valid_if is 0, so IF/ID takes a bubble.
            pc_en = 1'b0;
        end
    end

endmodule
