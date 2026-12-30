// load_use_detector.v - the instruction in ID needs the result of a load that is in EX

module load_use_detector (
    input  wire       valid_id,
    input  wire [4:0] rs1,
    input  wire [4:0] rs2,
    input  wire       uses_rs1,
    input  wire       uses_rs2,
    input  wire       valid_ex,
    input  wire       mem_read_ex,
    input  wire [4:0] rd_ex,
    output wire       load_use_stall
);

    wire load_in_ex = valid_ex && mem_read_ex && (rd_ex != 5'd0);
    wire rs1_needs  = uses_rs1 && (rs1 == rd_ex);
    wire rs2_needs  = uses_rs2 && (rs2 == rd_ex);

    assign load_use_stall = valid_id && load_in_ex && (rs1_needs || rs2_needs);

endmodule
