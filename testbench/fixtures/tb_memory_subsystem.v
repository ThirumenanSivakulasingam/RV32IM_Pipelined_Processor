// tb_memory_subsystem.v - tests LSU, D-cache, DRAM controller and data memory together
// SYS-02: byte, half and word loads and stores
// SYS-07: misses, dirty write-back, reset during a miss
`timescale 1ns/1ps

module tb_memory_subsystem;

    reg clk = 0;
    reg rst_n = 0;
    always #5 clk = ~clk;

    // instruction in MEM
    reg         valid_mem = 0, mem_read = 0, mem_write = 0, mem_unsigned = 0;
    reg  [1:0]  mem_size = 0;
    reg  [31:0] mem_addr = 0, store_data = 0;
    wire [31:0] load_data;
    wire        lsu_done, mem_misaligned;

    // LSU to D-cache
    wire [31:0]  dc_addr, dc_wdata, dc_rdata;
    wire [3:0]   dc_be;
    wire         dc_we, dc_re, dc_valid, dc_ready, dc_hit, dcache_miss;
    // D-cache to controller
    wire         dmem_req, dmem_we, dmem_ready;
    wire [31:0]  dmem_addr;
    wire [127:0] dmem_wdata, dmem_rdata;
    // controller to RAM
    wire         ram_en, ram_we;
    wire [31:0]  ram_addr;
    wire [127:0] ram_wdata, ram_rdata;

    load_store_unit u_lsu (
        .valid_mem(valid_mem), .mem_addr(mem_addr), .store_data(store_data),
        .mem_read(mem_read), .mem_write(mem_write), .mem_size(mem_size), .mem_unsigned(mem_unsigned),
        .dc_rdata(dc_rdata), .dc_ready(dc_ready),
        .dc_addr(dc_addr), .dc_wdata(dc_wdata), .dc_be(dc_be), .dc_we(dc_we), .dc_re(dc_re), .dc_valid(dc_valid),
        .load_data(load_data), .lsu_done(lsu_done), .mem_misaligned(mem_misaligned)
    );

    dcache u_dcache (
        .clk(clk), .rst_n(rst_n),
        .dc_addr(dc_addr), .dc_wdata(dc_wdata), .dc_be(dc_be), .dc_we(dc_we), .dc_re(dc_re), .dc_valid(dc_valid),
        .dc_rdata(dc_rdata), .dc_ready(dc_ready), .dc_hit(dc_hit), .dcache_miss(dcache_miss),
        .dmem_rdata(dmem_rdata), .dmem_ready(dmem_ready), .dmem_req(dmem_req), .dmem_we(dmem_we),
        .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata)
    );

    dram_controller_model u_ctrl (
        .clk(clk), .rst_n(rst_n),
        .dmem_req(dmem_req), .dmem_we(dmem_we), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata),
        .dmem_rdata(dmem_rdata), .dmem_ready(dmem_ready),
        .ram_en(ram_en), .ram_we(ram_we), .ram_addr(ram_addr), .ram_wdata(ram_wdata), .ram_rdata(ram_rdata)
    );

    data_memory u_ram (
        .clk(clk), .ram_en(ram_en), .ram_we(ram_we), .ram_addr(ram_addr), .ram_wdata(ram_wdata), .ram_rdata(ram_rdata)
    );

    // event counters
    integer refill_count = 0, writeback_count = 0;
    always @(posedge clk)
        if (rst_n && dmem_ready) begin
            if (dmem_we) writeback_count = writeback_count + 1;
            else         refill_count    = refill_count + 1;
        end

    integer errors = 0, cycles;
    reg [31:0] got;

    task check(input [31:0] actual, input [31:0] expected, input [8*40:1] what);
        if (actual !== expected) begin
            errors = errors + 1;
            $display("   %0s: got %h, expected %h", what, actual, expected);
        end
    endtask

    // One load or store, held until the LSU says it is done
    task access(input write, input [1:0] size, input uns, input [31:0] addr, input [31:0] data);
        begin
            valid_mem = 1; mem_read = !write; mem_write = write;
            mem_size = size; mem_unsigned = uns; mem_addr = addr; store_data = data;
            cycles = 0;
            @(negedge clk);
            while (lsu_done !== 1'b1 && cycles < 500) begin
                @(negedge clk);
                cycles = cycles + 1;
            end
            if (cycles >= 500) check(0, 1, "access finishes within 500 cycles");
            got = load_data;
            @(posedge clk); #1;
            valid_mem = 0; mem_read = 0; mem_write = 0;
        end
    endtask

    task store(input [1:0] size, input [31:0] addr, input [31:0] data);
        access(1, size, 0, addr, data);
    endtask

    task load(input [1:0] size, input uns, input [31:0] addr, input [31:0] expected, input [8*40:1] what);
        begin
            access(0, size, uns, addr, 0);
            check(got, expected, what);
        end
    endtask

    task finish_test(input [8*6:1] id);
        begin
            if (errors == 0) $display("%0s PASS", id);
            else             $display("%0s FAIL", id);
            errors = 0;
        end
    endtask

    initial begin
        repeat (3) @(posedge clk);
        #1 rst_n = 1;

        // ---- SYS-02 ----
        store(2'b10, 32'h1000, 32'h80FF7F01);
        load(2'b10, 0, 32'h1000, 32'h80FF7F01, "LW");
        load(2'b00, 0, 32'h1000, 32'h00000001, "LB byte 0");
        load(2'b00, 0, 32'h1002, 32'hFFFFFFFF, "LB byte 2");
        load(2'b00, 1, 32'h1002, 32'h000000FF, "LBU byte 2");
        load(2'b00, 0, 32'h1003, 32'hFFFFFF80, "LB byte 3");
        load(2'b01, 0, 32'h1000, 32'h00007F01, "LH low half");
        load(2'b01, 0, 32'h1002, 32'hFFFF80FF, "LH high half");
        load(2'b01, 1, 32'h1002, 32'h000080FF, "LHU high half");
        store(2'b00, 32'h1001, 32'h000000AB);
        load(2'b10, 0, 32'h1000, 32'h80FFAB01, "word after SB");
        store(2'b01, 32'h1002, 32'h0000BEEF);
        load(2'b10, 0, 32'h1000, 32'hBEEFAB01, "word after SH");
        check(refill_count, 1, "refills for one line");
        finish_test("SYS-02");

        // ---- SYS-07 ---- 0x1040, 0x1840 and 0x2040 share one set
        store(2'b10, 32'h1040, 32'hAAAA0001);
        check(u_ram.lines[12'h104][31:0], 32'h00000000, "RAM before the eviction");
        load(2'b10, 0, 32'h1840, 32'h00000000, "LW from the second way");
        load(2'b10, 0, 32'h2040, 32'h00000000, "LW that evicts the dirty line");
        check(writeback_count, 1, "write-backs");
        check(u_ram.lines[12'h104][31:0], 32'hAAAA0001, "RAM after the eviction");
        load(2'b10, 0, 32'h1040, 32'hAAAA0001, "LW of the evicted line");

        // reset while a miss is waiting for memory
        valid_mem = 1; mem_read = 1; mem_size = 2'b10; mem_addr = 32'h3000;
        repeat (3) @(posedge clk);
        #1 rst_n = 0; valid_mem = 0; mem_read = 0;
        repeat (2) @(posedge clk);
        #1 rst_n = 1;
        load(2'b10, 0, 32'h1040, 32'hAAAA0001, "LW after the reset");
        load(2'b10, 0, 32'h3000, 32'h00000000, "LW of the interrupted line");
        finish_test("SYS-07");

        $finish;
    end

endmodule
