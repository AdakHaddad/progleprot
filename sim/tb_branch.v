/*
 * Branch Instruction Testbench
 * Tests BEQZ, BNEZ, BLTZ, BGEZ, JAL, JALR
 */

`timescale 1ns/1ps

module tb_branch;

    reg clk;
    reg rst_n;
    reg cpu_start;
    wire cpu_done;
    wire cpu_error;
    wire [15:0] pc_debug;

    // Program memory interface
    wire [15:0] prog_addr;
    wire [15:0] prog_data;

    // Timer interface
    wire timer_wr_en;
    wire [6:0] timer_wr_addr;
    wire [15:0] timer_wr_data;
    wire [15:0] timer_rd_data;

    // Pin interface
    wire pin_wr_en;
    wire [3:0] pin_wr_addr;
    wire [15:0] pin_wr_data;
    wire [15:0] pin_rd_data;

    // Host interface
    wire host_wr_en;
    wire [3:0] host_wr_addr;
    wire [15:0] host_wr_data;
    wire [15:0] host_rd_data;

    // Debug register read
    wire [3:0] dbg_reg_idx;
    wire [15:0] dbg_reg_data;

    // Test program memory
    reg [15:0] prog_mem [0:2047];
    integer i;

    // Program loader
    initial begin
        // Initialize program memory
        for (i = 0; i < 2048; i = i + 1) begin
            prog_mem[i] = 16'h0000;
        end

        // Test program at word address 0
        // x1 = 5, x2 = 0, x3 = -1 (0xFFFF), x4 = 10
        
        // ADDI x1, 5     -> 0x8105
        prog_mem[0] = 16'h8105;
        // ADDI x2, 0     -> 0x8200
        prog_mem[1] = 16'h8200;
        // ADDI x3, -1    -> 0x83FF (sign extended)
        prog_mem[2] = 16'h83FF;
        // ADDI x4, 10    -> 0x840A
        prog_mem[3] = 16'h840A;
        
        // BEQZ x1, skip1 (offset=2) -> should NOT branch (x1=5)
        // 0xA102
        prog_mem[4] = 16'hA102;
        // ADDI x5, 100   -> 0x8564 (should execute)
        prog_mem[5] = 16'h8564;
        // skip1:
        // ADDI x5, 200   -> 0x85C8 (should execute after BEQZ)
        prog_mem[6] = 16'h85C8;
        
        // BNEZ x2, skip2 (offset=2) -> should NOT branch (x2=0)
        // 0xB202
        prog_mem[7] = 16'hB202;
        // ADDI x6, 300   -> 0x862C (should execute)
        prog_mem[8] = 16'h862C;
        // skip2:
        // ADDI x6, 400   -> 0x8690 (should execute after BNEZ)
        prog_mem[8+1] = 16'h8690;
        
        // BLTZ x3, skip3 (offset=2) -> SHOULD branch (x3=-1 < 0)
        // 0xC302
        prog_mem[10] = 16'hC302;
        // ADDI x7, 500   -> 0x87F4 (should be SKIPPED)
        prog_mem[11] = 16'h87F4;
        // skip3:
        // ADDI x7, 600   -> 0x8758 (should execute)
        prog_mem[12] = 16'h8758;
        
        // BGEZ x4, skip4 (offset=2) -> SHOULD branch (x4=10 >= 0)
        // 0xD402
        prog_mem[13] = 16'hD402;
        // ADDI x8, 700   -> 0x88BC (should be SKIPPED)
        prog_mem[14] = 16'h88BC;
        // skip4:
        // ADDI x8, 800   -> 0x8830 (should execute)
        prog_mem[15] = 16'h8830;
        
        // JAL x9, end (offset=4) -> x9 = PC+2, jump to end
        // 0xE904
        prog_mem[16] = 16'hE904;
        // ADDI x10, 900  -> 0x8A54 (should be SKIPPED)
        prog_mem[17] = 16'h8A54;
        // ADDI x11, 1000 -> 0x8BBC (should be SKIPPED)
        prog_mem[18] = 16'h8BBC;
        // ADDI x12, 1100 -> 0x8C24 (should be SKIPPED)
        prog_mem[19] = 16'h8C24;
        // end:
        // HALT
        prog_mem[20] = 16'hFFFF;
    end

    assign prog_data = prog_mem[prog_addr];

    // Tie off unused interfaces
    assign timer_rd_data = 16'h0000;
    assign pin_rd_data = 16'h0000;
    assign host_rd_data = 16'h0000;
    assign dbg_reg_idx = 4'h0;

    // DUT
    emu_top dut (
        .clk(clk),
        .rst_n(rst_n),
        .prog_addr(prog_addr),
        .prog_data(prog_data),
        .timer_wr_en(timer_wr_en),
        .timer_wr_addr(timer_wr_addr),
        .timer_wr_data(timer_wr_data),
        .timer_rd_data(timer_rd_data),
        .pin_wr_en(pin_wr_en),
        .pin_wr_addr(pin_wr_addr),
        .pin_wr_data(pin_wr_data),
        .pin_rd_data(pin_rd_data),
        .host_wr_en(host_wr_en),
        .host_wr_addr(host_wr_addr),
        .host_wr_data(host_wr_data),
        .host_rd_data(host_rd_data),
        .cpu_start(cpu_start),
        .cpu_done(cpu_done),
        .cpu_error(cpu_error),
        .pc_debug(pc_debug),
        .dbg_reg_idx(dbg_reg_idx),
        .dbg_reg_data(dbg_reg_data)
    );

    // Clock
    initial clk = 0;
    always #10 clk = ~clk; // 50MHz

    // Test sequence
    initial begin
        rst_n = 0;
        cpu_start = 0;
        #50;
        rst_n = 1;
        #20;
        cpu_start = 1;
        #20;
        cpu_start = 0;
        
        // Wait for CPU to halt
        wait(cpu_done);
        #100;
        
        $display("=== Branch Test Results ===");
        $display("PC at HALT: %h", pc_debug);
        $display("Test completed");
        $finish;
    end

    // Timeout
    initial begin
        #100000;
        $display("TIMEOUT");
        $finish;
    end

endmodule
