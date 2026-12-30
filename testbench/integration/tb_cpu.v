// tb_cpu.v - runs a real program on the whole CPU
// Reads  program.hex   (made by assembler.py)
// Writes waves.vcd     (open it in VS Code)
//        pipeline.txt  (what is in each stage, cycle by cycle)
// Stops at a jump to itself (end: jal x0, end), at ECALL/EBREAK, or after MAX_CYCLES.
`timescale 1ns/1ps

module tb_cpu;

    parameter MAX_CYCLES = 100000;

    reg clk = 0;
    reg rst_n = 0;
    always #5 clk = ~clk;                  // 10 ns per cycle, for simulation only

    // ---------------- CPU and memories ----------------
    wire         imem_req, imem_ready, dmem_req, dmem_we, dmem_ready;
    wire [31:0]  imem_addr, dmem_addr;
    wire [127:0] imem_rdata, dmem_rdata, dmem_wdata;
    wire         ram_en, ram_we;
    wire [31:0]  ram_addr;
    wire [127:0] ram_wdata, ram_rdata;

    rv32im_core u_core (
        .clk(clk), .rst_n(rst_n),
        .imem_req(imem_req), .imem_addr(imem_addr), .imem_rdata(imem_rdata), .imem_ready(imem_ready),
        .dmem_req(dmem_req), .dmem_we(dmem_we), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata),
        .dmem_rdata(dmem_rdata), .dmem_ready(dmem_ready)
    );

    instruction_memory u_imem (
        .clk(clk), .rst_n(rst_n), .imem_req(imem_req), .imem_addr(imem_addr),
        .imem_rdata(imem_rdata), .imem_ready(imem_ready)
    );

    dram_controller_model u_dram (
        .clk(clk), .rst_n(rst_n), .dmem_req(dmem_req), .dmem_we(dmem_we), .dmem_addr(dmem_addr),
        .dmem_wdata(dmem_wdata), .dmem_rdata(dmem_rdata), .dmem_ready(dmem_ready),
        .ram_en(ram_en), .ram_we(ram_we), .ram_addr(ram_addr), .ram_wdata(ram_wdata), .ram_rdata(ram_rdata)
    );

    data_memory u_dmem (
        .clk(clk), .ram_en(ram_en), .ram_we(ram_we), .ram_addr(ram_addr), .ram_wdata(ram_wdata), .ram_rdata(ram_rdata)
    );

    wire        retire_valid, halted;
    wire [31:0] retire_pc, retire_count;

    retire_monitor u_retire (
        .clk(clk), .rst_n(rst_n), .valid_wb(u_core.valid_wb), .memwb_en(u_core.memwb_en),
        .rd_wb(u_core.rd_wb), .reg_write_wb(u_core.reg_write_wb), .wb_data(u_core.wb_data),
        .pc_plus4_wb(u_core.pc_plus4_wb), .event_wb(u_core.event_wb),
        .retire_valid(retire_valid), .retire_pc(retire_pc), .retire_count(retire_count), .halted(halted)
    );

    // ---------------- signals to look at in the waveform ----------------
    integer cycle = 0;                     // cycles since reset ended

    // Instruction name in each stage. Show these as ASCII in the waveform viewer.
    wire [8*7-1:0] stage_IF  = u_core.valid_if  ? name(u_core.instr) : "wait";
    wire [8*7-1:0] stage_ID  = u_core.valid_id  ? name(u_core.instr_id) : "-";
    wire [8*7-1:0] stage_EX  = u_core.valid_ex  ? name(at(u_core.pc_ex)) : "-";
    wire [8*7-1:0] stage_MEM = u_core.valid_mem ? name(at(u_core.pc_plus4_mem - 4)) : "-";
    wire [8*7-1:0] stage_WB  = u_core.valid_wb  ? name(at(u_core.pc_plus4_wb - 4)) : "-";

    // Registers x1 to x10 (a VCD file cannot hold the register array itself)
    wire [31:0] x1 = u_core.u_regs.regs[1], x2 = u_core.u_regs.regs[2], x3 = u_core.u_regs.regs[3];
    wire [31:0] x4 = u_core.u_regs.regs[4], x5 = u_core.u_regs.regs[5], x6 = u_core.u_regs.regs[6];
    wire [31:0] x7 = u_core.u_regs.regs[7], x8 = u_core.u_regs.regs[8], x9 = u_core.u_regs.regs[9];
    wire [31:0] x10 = u_core.u_regs.regs[10];

    function [31:0] at(input [31:0] address);
        at = u_imem.mem[address[13:2]];
    endfunction

    function [8*7-1:0] name(input [31:0] i);
        begin
            name = "???";
            case (i[6:0])
                7'h37: name = "lui";
                7'h17: name = "auipc";
                7'h6F: name = "jal";
                7'h67: name = "jalr";
                7'h0F: name = "fence";
                7'h73: name = i[20] ? "ebreak" : "ecall";
                7'h63: case (i[14:12]) 0: name = "beq"; 1: name = "bne"; 4: name = "blt"; 5: name = "bge"; 6: name = "bltu"; 7: name = "bgeu"; endcase
                7'h03: case (i[14:12]) 0: name = "lb"; 1: name = "lh"; 2: name = "lw"; 4: name = "lbu"; 5: name = "lhu"; endcase
                7'h23: case (i[14:12]) 0: name = "sb"; 1: name = "sh"; 2: name = "sw"; endcase
                7'h13: case (i[14:12])
                    0: name = (i == 32'h13) ? "nop" : "addi";
                    1: name = "slli"; 2: name = "slti"; 3: name = "sltiu"; 4: name = "xori";
                    5: name = i[30] ? "srai" : "srli"; 6: name = "ori"; 7: name = "andi";
                endcase
                7'h33: if (i[25])
                    case (i[14:12]) 0: name = "mul"; 1: name = "mulh"; 2: name = "mulhsu"; 3: name = "mulhu"; 4: name = "div"; 5: name = "divu"; 6: name = "rem"; 7: name = "remu"; endcase
                else
                    case (i[14:12])
                        0: name = i[30] ? "sub" : "add"; 1: name = "sll"; 2: name = "slt"; 3: name = "sltu"; 4: name = "xor";
                        5: name = i[30] ? "sra" : "srl"; 6: name = "or"; 7: name = "and";
                    endcase
            endcase
        end
    endfunction

    // ---------------- run ----------------
    integer pipe, r, finished = 0, finished_cycle = 0;
    reg [31:0] last_pc = 32'hFFFFFFFF;
    reg        stop = 0;

    initial begin
        $dumpfile("waves.vcd");
        $dumpvars(0, tb_cpu);
        pipe = $fopen("pipeline.txt", "w");
        $fdisplay(pipe, "cycle  IF       ID       EX       MEM      WB       notes");
        repeat (3) @(posedge clk);
        #1 rst_n = 1;
    end

    // Sampled in the middle of the cycle, when every signal is stable
    always @(negedge clk) if (rst_n && !stop) begin
        cycle = cycle + 1;
        $fwrite(pipe, "%5d  %-8s %-8s %-8s %-8s %-8s", cycle, text(stage_IF), text(stage_ID), text(stage_EX), text(stage_MEM), text(stage_WB));
        if (u_core.dcache_miss)         $fwrite(pipe, " D-cache wait");
        else if (u_core.md_busy)        $fwrite(pipe, " multiply/divide wait");
        else if (u_core.pc_src)         $fwrite(pipe, " redirect to %0h, 2 flushed", u_core.br_target);
        else if (u_core.load_use_stall) $fwrite(pipe, " load-use stall");
        if (!u_core.dcache_miss && u_core.valid_ex) begin
            if (u_core.fwdA_sel != 0) $fwrite(pipe, " A<-%0s", u_core.fwdA_sel == 1 ? "MEM" : "WB");
            if (u_core.fwdB_sel != 0) $fwrite(pipe, " B<-%0s", u_core.fwdB_sel == 1 ? "MEM" : "WB");
        end
        $fwrite(pipe, "\n");

        if (retire_valid) begin
            if (retire_pc === last_pc) stop = 1;          // a jump to itself
            else begin finished = finished + 1; finished_cycle = cycle; end
            last_pc = retire_pc;
        end
        if (halted) stop = 1;
        if (cycle >= MAX_CYCLES) begin
            $display("TIMEOUT after %0d cycles. Does the program end with  end: jal x0, end ?", cycle);
            stop = 1;
        end

        if (stop) begin
            for (r = 0; r < 32; r = r + 1) $display("REG x%0d %h", r, u_core.u_regs.regs[r]);
            $display("STAT instructions %0d", finished);
            $display("STAT cycles %0d", finished_cycle);
            $fclose(pipe);
            $finish;
        end
    end

    function automatic string text(input [8*7-1:0] s);
        text = $sformatf("%0s", s);
    endfunction

endmodule
