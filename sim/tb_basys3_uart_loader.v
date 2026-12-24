`timescale 1ns/1ps
module IOBUF(input wire I, input wire T, output wire O, inout wire IO);
    assign IO = T ? 1'bz : I;
    assign O = IO;
endmodule

module tb_basys3_uart_loader;
    reg clk_100mhz = 0;
    reg btn0 = 1;
    reg [15:0] sw = 0;
    reg uart_rx = 1;
    tri [7:0] ja;
    tri [7:0] jb;
    wire [15:0] led;
    wire uart_tx;
    // UART baud timing is based on the top's divided 50 MHz clock.
    localparam BIT_CYCLES = 868; // 434 cycles at 50 MHz = 868 at 100 MHz

    always #5 clk_100mhz = ~clk_100mhz;

    basys3_protocol_emu dut (
        .clk_100mhz(clk_100mhz), .btn0(btn0), .sw(sw), .led(led),
        .ja(ja), .jb(jb), .uart_rx(uart_rx), .uart_tx(uart_tx)
    );

    task uart_bit(input reg value);
        begin uart_rx = value; repeat (BIT_CYCLES) @(posedge clk_100mhz); end
    endtask

    task uart_byte(input [7:0] value);
        integer b;
        begin
            uart_bit(1'b0);
            for (b = 0; b < 8; b = b + 1) uart_bit(value[b]);
            uart_bit(1'b1);
        end
    endtask

    initial begin
        repeat (8) @(posedge clk_100mhz);
        btn0 = 0;
        repeat (8) @(posedge clk_100mhz);
        // Write HALT at address zero using the documented five-byte command.
        uart_byte(8'h01); uart_byte(8'h00); uart_byte(8'h00);
        uart_byte(8'hFF); uart_byte(8'hFF);
        repeat (8) @(posedge clk_100mhz);
        if (dut.u_emu_top.u_prog_ram.mem[0] !== 16'hFFFF) begin
            $display("FAIL UART write parser stored %h", dut.u_emu_top.u_prog_ram.mem[0]); $fatal(1);
        end
        // Start is exactly three bytes: command plus big-endian word count.
        uart_byte(8'h02); uart_byte(8'h00); uart_byte(8'h01);
        repeat (100) @(posedge clk_100mhz);
        if (dut.u_emu_top.cpu_running !== 1'b0 || dut.u_emu_top.u_cpu.wb_is_halt !== 1'b1) begin
            $display("FAIL UART start parser did not run HALT image"); $fatal(1);
        end
        $display("PASS Basys3 UART five-byte WRITE and three-byte START reach emu_top");
        $finish;
    end

    initial begin #2000000000; $display("FAIL UART loader timeout"); $fatal(1); end
endmodule
