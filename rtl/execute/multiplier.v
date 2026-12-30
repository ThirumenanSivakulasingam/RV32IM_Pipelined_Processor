// multiplier.v - MUL, MULH, MULHSU, MULHU. Answers two cycles after mul_start.
// The operands are captured at start, because forwarded values can disappear while EX waits.
// Each operand gets a 33rd bit: its sign bit if signed, 0 if unsigned.
// One signed 33 x 33 multiply then covers all four instructions.

module multiplier (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        mul_start,
    input  wire [1:0]  mul_op,        // 00 MUL, 01 MULH, 10 MULHSU, 11 MULHU
    input  wire [31:0] opA,
    input  wire [31:0] opB,
    output wire [31:0] mul_res,       // stays valid until the next start
    output reg         mul_busy,
    output reg         mul_done
);

    localparam MUL = 2'b00, MULH = 2'b01, MULHSU = 2'b10;

    wire a_signed = (mul_op == MULH) || (mul_op == MULHSU);
    wire b_signed = (mul_op == MULH);

    reg signed [32:0] a;
    reg signed [32:0] b;
    reg        [1:0]  op;

    wire signed [65:0] product = a * b;

    assign mul_res = (op == MUL) ? product[31:0] : product[63:32];

    always @(posedge clk) begin
        if (!rst_n) begin
            mul_busy <= 1'b0;
            mul_done <= 1'b0;
            a        <= 33'd0;
            b        <= 33'd0;
            op       <= 2'b00;
        end else begin
            mul_busy <= mul_start;
            mul_done <= mul_busy;
            if (mul_start) begin
                a  <= {a_signed && opA[31], opA};
                b  <= {b_signed && opB[31], opB};
                op <= mul_op;
            end
        end
    end

endmodule
