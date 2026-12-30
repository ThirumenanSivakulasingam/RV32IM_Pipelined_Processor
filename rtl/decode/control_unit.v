// control_unit.v - decodes one instruction into every control signal
// All outputs are set to safe values first, so an unknown encoding changes nothing.
// The alu_op codes must be the same as in alu.v.

module control_unit (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,
    input  wire [4:0] rs2,            // instr[24:20], tells ECALL from EBREAK
    // EX
    output reg  [3:0] alu_op,
    output reg        alu_src_b,      // 0 = rs2, 1 = immediate
    output reg  [1:0] res_sel,        // 00 ALU, 01 MUL, 10 DIV, 11 address adder
    output wire [1:0] mul_op,
    output wire [1:0] div_op,
    output wire [2:0] br_type,
    output reg        is_branch,
    output reg        is_jal,
    output reg        is_jalr,
    // MEM
    output reg        mem_read,
    output reg        mem_write,
    output wire [1:0] mem_size,
    output wire       mem_unsigned,
    // WB
    output reg        reg_write,
    output reg  [1:0] wb_sel,         // 00 result, 01 load, 10 PC+4
    // hazard information
    output reg        uses_rs1,
    output reg        uses_rs2,
    // PROVISIONAL codes: 0 none, 1 ECALL, 2 EBREAK, 3 illegal
    output reg  [2:0] event_id
);

    localparam OP_REG    = 7'b0110011;
    localparam OP_IMM    = 7'b0010011;
    localparam OP_LOAD   = 7'b0000011;
    localparam OP_STORE  = 7'b0100011;
    localparam OP_BRANCH = 7'b1100011;
    localparam OP_JAL    = 7'b1101111;
    localparam OP_JALR   = 7'b1100111;
    localparam OP_LUI    = 7'b0110111;
    localparam OP_AUIPC  = 7'b0010111;
    localparam OP_FENCE  = 7'b0001111;
    localparam OP_SYSTEM = 7'b1110011;

    localparam ALU_ADD = 4'd0, ALU_SUB = 4'd1, ALU_AND  = 4'd2, ALU_OR   = 4'd3,
               ALU_XOR = 4'd4, ALU_SLL = 4'd5, ALU_SRL  = 4'd6, ALU_SRA  = 4'd7,
               ALU_SLT = 4'd8, ALU_SLTU = 4'd9, ALU_COPY_B = 4'd10;

    localparam EV_NONE = 3'd0, EV_ECALL = 3'd1, EV_EBREAK = 3'd2, EV_ILLEGAL = 3'd3;

    // These are plain copies of funct3. They only matter for their own instruction class.
    assign mul_op       = funct3[1:0];
    assign div_op       = funct3[1:0];
    assign br_type      = funct3;
    assign mem_size     = funct3[1:0];
    assign mem_unsigned = funct3[2];

    wire f7_zero = (funct7 == 7'b0000000);
    wire f7_alt  = (funct7 == 7'b0100000);   // SUB, SRA, SRAI
    wire f7_m    = (funct7 == 7'b0000001);   // M extension

    // ALU operation from funct3. SUB is chosen separately, because ADDI has no SUB form.
    reg [3:0] f3_op;
    always @(*) begin
        case (funct3)
            3'b000:  f3_op = ALU_ADD;
            3'b001:  f3_op = ALU_SLL;
            3'b010:  f3_op = ALU_SLT;
            3'b011:  f3_op = ALU_SLTU;
            3'b100:  f3_op = ALU_XOR;
            3'b101:  f3_op = f7_alt ? ALU_SRA : ALU_SRL;
            3'b110:  f3_op = ALU_OR;
            default: f3_op = ALU_AND;
        endcase
    end

    always @(*) begin
        // safe defaults
        alu_op    = ALU_ADD;
        alu_src_b = 1'b0;
        res_sel   = 2'b00;
        is_branch = 1'b0;
        is_jal    = 1'b0;
        is_jalr   = 1'b0;
        mem_read  = 1'b0;
        mem_write = 1'b0;
        reg_write = 1'b0;
        wb_sel    = 2'b00;
        uses_rs1  = 1'b0;
        uses_rs2  = 1'b0;
        event_id  = EV_ILLEGAL;       // cleared by every legal encoding below

        case (opcode)
            OP_REG: begin
                if (f7_m) begin
                    res_sel   = funct3[2] ? 2'b10 : 2'b01;
                    reg_write = 1'b1;
                    uses_rs1  = 1'b1;
                    uses_rs2  = 1'b1;
                    event_id  = EV_NONE;
                end else if (f7_zero || (f7_alt && (funct3 == 3'b000 || funct3 == 3'b101))) begin
                    alu_op    = (f7_alt && funct3 == 3'b000) ? ALU_SUB : f3_op;
                    reg_write = 1'b1;
                    uses_rs1  = 1'b1;
                    uses_rs2  = 1'b1;
                    event_id  = EV_NONE;
                end
            end

            OP_IMM: begin
                // Only the shifts restrict the upper bits
                if ((funct3 != 3'b001 && funct3 != 3'b101) || f7_zero ||
                    (f7_alt && funct3 == 3'b101)) begin
                    alu_op    = f3_op;
                    alu_src_b = 1'b1;
                    reg_write = 1'b1;
                    uses_rs1  = 1'b1;
                    event_id  = EV_NONE;
                end
            end

            OP_LOAD: begin
                if (funct3 != 3'b011 && funct3 != 3'b110 && funct3 != 3'b111) begin
                    alu_src_b = 1'b1;
                    mem_read  = 1'b1;
                    reg_write = 1'b1;
                    wb_sel    = 2'b01;
                    uses_rs1  = 1'b1;
                    event_id  = EV_NONE;
                end
            end

            OP_STORE: begin
                if (funct3 == 3'b000 || funct3 == 3'b001 || funct3 == 3'b010) begin
                    alu_src_b = 1'b1;
                    mem_write = 1'b1;
                    uses_rs1  = 1'b1;
                    uses_rs2  = 1'b1;
                    event_id  = EV_NONE;
                end
            end

            OP_BRANCH: begin
                if (funct3 != 3'b010 && funct3 != 3'b011) begin
                    is_branch = 1'b1;
                    uses_rs1  = 1'b1;
                    uses_rs2  = 1'b1;
                    event_id  = EV_NONE;
                end
            end

            OP_JAL: begin
                is_jal    = 1'b1;
                reg_write = 1'b1;
                wb_sel    = 2'b10;
                event_id  = EV_NONE;
            end

            OP_JALR: begin
                if (funct3 == 3'b000) begin
                    is_jalr   = 1'b1;
                    reg_write = 1'b1;
                    wb_sel    = 2'b10;
                    uses_rs1  = 1'b1;
                    event_id  = EV_NONE;
                end
            end

            OP_LUI: begin
                alu_op    = ALU_COPY_B;
                alu_src_b = 1'b1;
                reg_write = 1'b1;
                event_id  = EV_NONE;
            end

            OP_AUIPC: begin
                res_sel   = 2'b11;
                reg_write = 1'b1;
                event_id  = EV_NONE;
            end

            OP_FENCE: begin
                // One in-order core with one blocking D-cache already keeps memory order
                if (funct3 == 3'b000)
                    event_id = EV_NONE;
            end

            OP_SYSTEM: begin
                if (funct3 == 3'b000 && f7_zero && rs2 == 5'd0)
                    event_id = EV_ECALL;
                else if (funct3 == 3'b000 && f7_zero && rs2 == 5'd1)
                    event_id = EV_EBREAK;
            end

            default: event_id = EV_ILLEGAL;
        endcase
    end

endmodule
