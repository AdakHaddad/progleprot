/*
 * SPI Master Testbench - Debug version
 */
module tb_spi_debug;

    reg clk = 0;
    reg rst_n = 0;
    reg [7:0] ui_in = 8'h00;
    reg [7:0] uio_in = 8'hFF;
    wire [7:0] uo_out;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;

    reg [3:0] dbg_reg_idx = 4'd0;
    wire [15:0] dbg_reg_data;

    emu_top #(
        .NUM_PINS(8),
        .PROG_DEPTH(2048),
        .PROG_W(16),
        .ADDR_W(16)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .pin_in(ui_in),
        .pin_out(uo_out),
        .pin_oe(uio_oe[7:0]),
        .spi_sck(uio_in[0]),
        .spi_mosi(uio_in[1]),
        .spi_miso(uio_out[0]),
        .spi_cs_n(uio_in[2]),
        .cpu_running(uio_out[1]),
        .cpu_error(uio_out[2]),
        .dbg_reg_idx(dbg_reg_idx),
        .dbg_reg_data(dbg_reg_data)
    );

    always #10 clk = ~clk;

    task wait_clk(input integer n);
        integer j;
        begin for (j = 0; j < n; j = j + 1) @(negedge clk); end
    endtask

    function [63:0] make_spi_cmd;
        input [31:0] data;
        input [15:0] addr;
        input [7:0]  cmd;
        begin
            make_spi_cmd = {data, addr, cmd, 8'h00};
        end
    endfunction

    task spi_write(input [15:0] addr, input [31:0] data);
        integer b;
        reg [63:0] cmd;
        begin
            cmd = make_spi_cmd(data, addr, 8'h01);
            uio_in[2] = 0;
            wait_clk(2);
            for (b = 63; b >= 0; b = b - 1) begin
                uio_in[1] = cmd[b];
                uio_in[0] = 0; wait_clk(2);
                uio_in[0] = 1; wait_clk(2);
            end
            uio_in[2] = 1;
            wait_clk(4);
        end
    endtask

    task spi_run(input [15:0] length);
        integer b;
        reg [63:0] cmd;
        begin
            cmd = make_spi_cmd(32'h0, length, 8'h03);
            uio_in[2] = 0;
            wait_clk(2);
            for (b = 63; b >= 0; b = b - 1) begin
                uio_in[1] = cmd[b];
                uio_in[0] = 0; wait_clk(2);
                uio_in[0] = 1; wait_clk(2);
            end
            uio_in[2] = 1;
            wait_clk(10);
        end
    endtask

    // Simplified program: init + CS low + HALT
    localparam [15:0] INS_ADDI_x1_00  = 16'h8100;
    localparam [15:0] INS_ADDI_x2_80  = 16'h8280;
    localparam [15:0] INS_ADDI_x3_00  = 16'h8300;
    localparam [15:0] INS_ADDI_x4_00  = 16'h8400;
    localparam [15:0] INS_ADDI_x15_100 = 16'h8F00;
    localparam [15:0] INS_TUNING_x4_x1  = 16'hF641;
    localparam [15:0] INS_TUNING_x4_x2  = 16'hF642;
    localparam [15:0] INS_TUNING_x4_x15 = 16'hF64F;
    localparam [15:0] INS_ADDI_x12_03  = 16'h8C03;
    localparam [15:0] INS_TCFG_x4_x12  = 16'hF543;
    localparam [15:0] INS_ADDI_x5_00  = 16'h8500;
    localparam [15:0] INS_ADDI_x13_01 = 16'h8D01;
    localparam [15:0] INS_DIR_x5_x13  = 16'hF15D;
    localparam [15:0] INS_ADDI_x6_02  = 16'h8602;
    localparam [15:0] INS_DIR_x6_x13  = 16'hF16D;
    localparam [15:0] INS_ADDI_x7_03  = 16'h8703;
    localparam [15:0] INS_DIR_x7_x13  = 16'hF17D;
    localparam [15:0] INS_ADDI_x14_01 = 16'h8E01;
    localparam [15:0] INS_PINSEL_x6_x14 = 16'hF76E;
    localparam [15:0] INS_ADDI_x7_00  = 16'h8700;
    localparam [15:0] INS_OUT_x7_x7   = 16'hF077;
    localparam [15:0] INS_HALT        = 16'hFFFF;

    initial begin
        rst_n = 0;
        wait_clk(4);
        rst_n = 1;
        wait_clk(4);

        $display("=== SPI Debug Test ===");

        // Load program
        spi_write(16'h0000, {INS_ADDI_x2_80,  INS_ADDI_x1_00});
        spi_write(16'h0002, {INS_ADDI_x4_00,  INS_ADDI_x3_00});
        spi_write(16'h0004, {INS_ADDI_x15_100, INS_ADDI_x12_03});
        spi_write(16'h0006, {INS_TUNING_x4_x1,  INS_TUNING_x4_x2});
        spi_write(16'h0008, {INS_TUNING_x4_x15, INS_TCFG_x4_x12});
        spi_write(16'h000A, {INS_ADDI_x5_00,  INS_ADDI_x13_01});
        spi_write(16'h000C, {INS_DIR_x5_x13,  INS_ADDI_x6_02});
        spi_write(16'h000E, {INS_DIR_x6_x13,  INS_ADDI_x7_03});
        spi_write(16'h0010, {INS_DIR_x7_x13,  INS_ADDI_x14_01});
        spi_write(16'h0012, {INS_PINSEL_x6_x14, INS_ADDI_x7_00});
        spi_write(16'h0014, {INS_OUT_x7_x7,   INS_HALT});

        $display("Program loaded. Starting CPU...");
        spi_run(16'd44);  // 22 instructions * 2 bytes

        wait_clk(20000);

        $display("=== CPU Registers ===");
        dbg_reg_idx = 4'd1; wait_clk(1); $display("R1: %h", dbg_reg_data);
        dbg_reg_idx = 4'd2; wait_clk(1); $display("R2: %h", dbg_reg_data);
        dbg_reg_idx = 4'd3; wait_clk(1); $display("R3: %h", dbg_reg_data);
        dbg_reg_idx = 4'd4; wait_clk(1); $display("R4: %h", dbg_reg_data);
        dbg_reg_idx = 4'd5; wait_clk(1); $display("R5: %h", dbg_reg_data);
        dbg_reg_idx = 4'd6; wait_clk(1); $display("R6: %h", dbg_reg_data);
        dbg_reg_idx = 4'd7; wait_clk(1); $display("R7: %h", dbg_reg_data);
        dbg_reg_idx = 4'd15; wait_clk(1); $display("R15: %h", dbg_reg_data);
        $display("PC: %h", dut.u_cpu.pc_debug);
        $display("cpu_running: %b", dut.u_cpu.cpu_running);
        $display("cpu_done: %b", dut.cpu_done);
        
        $display("=== Timer Status ===");
        $display("Timer 0 mode: %h", dut.u_timers.mode[0]);
        $display("Timer 0 tuning: %h", dut.u_timers.tuning_word[0]);
        $display("Timer 0 phase: %h", dut.u_timers.phase_acc[0]);
        $display("Timer 0 nco_clk: %b", dut.u_timers.nco_clk_out[0]);
        
        $display("=== Test Complete ===");
        $finish;
    end

    always @(posedge clk) begin
        if (dut.u_cpu.cpu_running != cpu_running_d) begin
            $display("t=%0t CPU running: %b -> %b (PC=%h, pipe_st=%d)", $time, cpu_running_d, dut.u_cpu.cpu_running, dut.u_cpu.pc_debug, dut.u_cpu.pipe_st);
            cpu_running_d = dut.u_cpu.cpu_running;
            if (!dut.u_cpu.cpu_running) begin
                $finish;
            end
        end
    end
    reg cpu_running_d = 0;

    initial begin #100000; $display("TIMEOUT"); $finish; end

endmodule
