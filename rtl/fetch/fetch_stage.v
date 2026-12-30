// fetch_stage.v - IF: program counter and instruction cache

module fetch_stage (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         pc_en,
    input  wire         pc_src,
    input  wire [31:0]  br_target,
    input  wire [127:0] imem_rdata,
    input  wire         imem_ready,
    output wire         valid_if,
    output wire [31:0]  pc,
    output wire [31:0]  pc_plus4,
    output wire [31:0]  instr,
    output wire         icache_miss,
    output wire         imem_req,
    output wire [31:0]  imem_addr
);

    wire icache_hit;

    program_counter u_pc (
        .clk(clk), .rst_n(rst_n),
        .pc_en(pc_en), .pc_src(pc_src), .br_target(br_target),
        .pc(pc), .pc_plus4(pc_plus4)
    );

    icache u_icache (
        .clk(clk), .rst_n(rst_n), .pc(pc),
        .imem_rdata(imem_rdata), .imem_ready(imem_ready),
        .instr(instr), .icache_hit(icache_hit), .icache_miss(icache_miss),
        .imem_req(imem_req), .imem_addr(imem_addr)
    );

    assign valid_if = icache_hit;         // no instruction while a miss is pending

endmodule
