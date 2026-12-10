/*
 * Gate-level testbench for UART firmware on emu_top_ihp (IHP tech mapped)
 * Uses IHP standard cell library for simulation
 */
`timescale 1ns/1ps

module tb_emu_uart_gl_mapped;

    reg clk = 0;
    reg rst_n = 0;
    reg [7:0] pin_in = 8'h00;
    wire [7:0] pin_out;
    wire [7:0] pin_oe;
    reg spi_sck = 1;
    reg spi_mosi = 1;
    wire spi_miso;
    reg spi_cs_n = 1;
    wire cpu_running;
    wire cpu_error;
    reg [3:0] dbg_reg_idx = 4'd0;
    wire [15:0] dbg_reg_data;
    
    // VDD/VSS for standard cells with power pins
    wire VDD = 1'b1;
    wire VSS = 1'b0;

    // Instantiate the gate-level mapped top module
    emu_top_ihp dut (
        .clk(clk),
        .rst_n(rst_n),
        .pin_in(pin_in),
        .pin_out(pin_out),
        .pin_oe(pin_oe),
        .spi_sck(spi_sck),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),
        .spi_cs_n(spi_cs_n),
        .cpu_running(cpu_running),
        .cpu_error(cpu_error),
        .dbg_reg_idx(dbg_reg_idx),
        .dbg_reg_data(dbg_reg_data)
    );

    always #10 clk = ~clk;  // 50MHz = 20ns period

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
            cmd = make_spi_cmd(data, addr, 8'h01);  // CMD_WRITE = 0x01
            spi_cs_n = 0;  // CS_N low
            wait_clk(2);
            for (b = 63; b >= 0; b = b - 1) begin
                spi_mosi = cmd[b];
                spi_sck = 0; wait_clk(2);  // SCK low
                spi_sck = 1; wait_clk(2);  // SCK high
            end
            spi_cs_n = 1;  // CS_N high
            wait_clk(4);
        end
    endtask

    task spi_run(input [15:0] length);
        integer b;
        reg [63:0] cmd;
        begin
            cmd = make_spi_cmd(32'h0, length, 8'h03);  // CMD_RUN = 0x03
            spi_cs_n = 0;
            wait_clk(2);
            for (b = 63; b >= 0; b = b - 1) begin
                spi_mosi = cmd[b];
                spi_sck = 0; wait_clk(2);
                spi_sck = 1; wait_clk(2);
            end
            spi_cs_n = 1;
            wait_clk(10);
        end
    endtask

    // UART firmware instructions (same as RTL test)
    localparam [15:0] INS_ADDI_x1_29  = 16'h8129;
    localparam [15:0] INS_ADDI_x2_5C  = 16'h825C;
    localparam [15:0] INS_ADDI_x3_0F  = 16'h830F;
    localparam [15:0] INS_ADDI_x4_00  = 16'h8400;
    localparam [15:0] INS_ADDI_x5_00  = 16'h8500;
    localparam [15:0] INS_ADDI_x6_01  = 16'h8601;
    localparam [15:0] INS_DIR_x5      = 16'hF150;
    localparam [15:0] INS_DIR_x6      = 16'hF160;
    localparam [15:0] INS_ADDI_x7_55  = 16'h8755;
    localparam [15:0] INS_ADDI_x8_00  = 16'h8800;
    localparam [15:0] INS_ADDI_x9_0A  = 16'h890A;
    localparam [15:0] INS_ADDI_x10_00 = 16'h8A00;
    localparam [15:0] INS_ADDI_x11_01 = 16'h8B01;
    localparam [15:0] INS_ADDI_x4_00_2= 16'h8400;
    localparam [15:0] INS_ADDI_x8_11  = 16'h8811;
    localparam [15:0] INS_ADDI_x7_00  = 16'h8700;
    localparam [15:0] INS_OUT_x5_x7   = 16'hF057;
    localparam [15:0] INS_WAIT_x4_x8  = 16'hF248;
    localparam [15:0] INS_ADDI_x7_01  = 16'h8701;
    localparam [15:0] INS_OUT_x5_x7_2 = 16'hF057;
    localparam [15:0] INS_ADDI_x7_00_2= 16'h8700;
    localparam [15:0] INS_HALT        = 16'hFFFF;

    initial begin
        rst_n = 0;
        wait_clk(4);
        rst_n = 1;
        wait_clk(4);

        $display("=== Gate-Level emu_top_ihp UART Firmware Test (Mapped) ===");

        // Load program: 12 init instructions + TX loop
        spi_write(16'h0000, {INS_ADDI_x2_5C,  INS_ADDI_x1_29});
        spi_write(16'h0002, {INS_ADDI_x4_00,  INS_ADDI_x3_0F});
        spi_write(16'h0004, {INS_ADDI_x6_01,  INS_ADDI_x5_00});
        spi_write(16'h0006, {INS_DIR_x5,      INS_ADDI_x11_01});
        spi_write(16'h0008, {INS_DIR_x6,      INS_ADDI_x4_00_2});
        spi_write(16'h000A, {INS_ADDI_x8_11,  INS_ADDI_x7_00});
        spi_write(16'h000C, {INS_OUT_x5_x7,   INS_WAIT_x4_x8});
        spi_write(16'h000E, {INS_ADDI_x7_01,  INS_OUT_x5_x7_2});
        spi_write(16'h0010, {INS_WAIT_x4_x8,  INS_ADDI_x7_00_2});
        spi_write(16'h0012, {INS_HALT,        16'h0000});

        $display("Program loaded. Starting CPU...");
        spi_run(16'd48);

        // Wait for CPU to complete (longer for gate-level)
        wait_clk(1000000);

        $display("=== CPU Registers (via debug port) ===");
        dbg_reg_idx = 4'd0; wait_clk(1); $display("R0 (x0): %h", dbg_reg_data);
        dbg_reg_idx = 4'd1; wait_clk(1); $display("R1 (x1): %h (NCO inc low)", dbg_reg_data);
        dbg_reg_idx = 4'd2; wait_clk(1); $display("R2 (x2): %h (NCO inc mid)", dbg_reg_data);
        dbg_reg_idx = 4'd3; wait_clk(1); $display("R3 (x3): %h (NCO inc high)", dbg_reg_data);
        dbg_reg_idx = 4'd5; wait_clk(1); $display("R5 (x5): %h (TX pin)", dbg_reg_data);
        dbg_reg_idx = 4'd7; wait_clk(1); $display("R7 (x7): %h (TX data)", dbg_reg_data);
        $display("Pin 0 out: %b, Pin 0 OE: %b", pin_out[0], pin_oe[0]);
        $display("cpu_running: %b, cpu_error: %b", cpu_running, cpu_error);

        $display("=== Test Complete ===");
        $finish;
    end

    // Monitor TX pin and CPU state
    always @(posedge clk) begin
        if (cpu_running) begin
            $display("t=%0t cpu_running=%b pin0=%b oe=%b", $time, cpu_running, pin_out[0], pin_oe[0]);
        end
        if (!cpu_running && $time > 1000000) begin
            $display("t=%0t CPU STOPPED", $time);
        end
    end

    initial begin #100000000; $display("TIMEOUT"); $finish; end

endmodule
