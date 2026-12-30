// divider.v - DIV, DIVU, REM, REMU. One quotient bit per cycle, 32 steps.
// Signed values are divided as positive numbers and the sign is fixed at the end.
// Division by zero needs no special step: every subtraction succeeds, so the quotient
// becomes all ones and the remainder becomes the dividend, as RISC-V requires.

module divider (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        div_start,
    input  wire [1:0]  div_op,        // 00 DIV, 01 DIVU, 10 REM, 11 REMU
    input  wire [31:0] opA,           // dividend
    input  wire [31:0] opB,           // divisor
    output wire [31:0] div_res,       // stays valid until the next start
    output reg         div_busy,
    output reg         div_done
);

    reg [31:0] quotient;              // starts as the dividend, shifts out at the top
    reg [31:0] remainder;
    reg [31:0] divisor;
    reg [5:0]  steps;
    reg        want_rem;
    reg        negate_q;
    reg        negate_r;

    wire is_signed = !div_op[0];
    wire a_neg     = is_signed && opA[31];
    wire b_neg     = is_signed && opB[31];

    // Bring down the next dividend bit and try to subtract. Bit 32 = 1 means it did not fit.
    wire [32:0] shifted = {remainder, quotient[31]};
    wire [32:0] trial   = shifted - {1'b0, divisor};
    wire        fits    = !trial[32];

    assign div_res = want_rem ? (negate_r ? -remainder : remainder)
                              : (negate_q ? -quotient  : quotient);

    always @(posedge clk) begin
        if (!rst_n) begin
            div_busy  <= 1'b0;
            div_done  <= 1'b0;
            quotient  <= 32'd0;
            remainder <= 32'd0;
            divisor   <= 32'd0;
            steps     <= 6'd0;
            want_rem  <= 1'b0;
            negate_q  <= 1'b0;
            negate_r  <= 1'b0;
        end else begin
            div_done <= 1'b0;
            if (div_start) begin
                quotient  <= a_neg ? -opA : opA;
                divisor   <= b_neg ? -opB : opB;
                remainder <= 32'd0;
                steps     <= 6'd32;
                want_rem  <= div_op[1];
                negate_q  <= (a_neg != b_neg) && (opB != 32'd0);
                negate_r  <= a_neg;               // remainder follows the dividend
                div_busy  <= 1'b1;
            end else if (div_busy) begin
                remainder <= fits ? trial[31:0] : shifted[31:0];
                quotient  <= {quotient[30:0], fits};
                steps     <= steps - 6'd1;
                if (steps == 6'd1) begin
                    div_busy <= 1'b0;
                    div_done <= 1'b1;
                end
            end
        end
    end

endmodule
