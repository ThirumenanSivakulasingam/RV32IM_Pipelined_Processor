// pipeline_control.v - one start pulse per multiply or divide, and EX waits for the result
//   started : this instruction already had its start pulse
//   finished: its result is ready, but EX/MEM has not accepted it yet

module pipeline_control (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       valid_ex,
    input  wire [1:0] res_sel_ex,     // 01 multiply, 10 divide
    input  wire       mul_done,
    input  wire       div_done,
    input  wire       exmem_en,       // EX/MEM accepts the instruction in EX
    output wire       mul_start,
    output wire       div_start,
    output wire       md_busy
);

    reg started;
    reg finished;

    wire is_mul = valid_ex && (res_sel_ex == 2'b01);
    wire is_div = valid_ex && (res_sel_ex == 2'b10);
    wire is_md  = is_mul || is_div;

    assign mul_start = is_mul && !started;
    assign div_start = is_div && !started;

    wire result_ready = finished || (is_mul && mul_done) || (is_div && div_done);
    assign md_busy = is_md && !result_ready;

    always @(posedge clk) begin
        if (!rst_n) begin
            started  <= 1'b0;
            finished <= 1'b0;
        end else if (exmem_en) begin       // the instruction leaves EX
            started  <= 1'b0;
            finished <= 1'b0;
        end else if (is_md) begin
            started <= 1'b1;
            if (result_ready)
                finished <= 1'b1;
        end
    end

endmodule
