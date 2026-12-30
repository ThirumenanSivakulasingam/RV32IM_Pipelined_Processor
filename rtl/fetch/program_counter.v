// program_counter.v - fetch address, PC+4 adder and next-PC mux

module program_counter #(
    parameter BOOT_ADDR = 32'h0000_0000
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        pc_en,         // 0 = hold
    input  wire        pc_src,        // 1 = taken branch or jump
    input  wire [31:0] br_target,
    output reg  [31:0] pc,
    output wire [31:0] pc_plus4
);

    assign pc_plus4 = pc + 32'd4;

    wire [31:0] next_pc = pc_src ? br_target : pc_plus4;

    always @(posedge clk) begin
        if (!rst_n)
            pc <= BOOT_ADDR;
        else if (pc_en)
            pc <= next_pc;
    end

endmodule
