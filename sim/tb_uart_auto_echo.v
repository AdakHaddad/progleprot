`timescale 1ns/1ps
module tb_uart_auto_echo #(
    parameter integer BIT_PERIOD = 100
);
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg serial_in = 1'b1;
    wire serial_out;
    wire overflow;
    wire frame_error;

    always #10 clk = ~clk;

    uart_auto_echo #(.BIT_PERIOD(BIT_PERIOD)) dut (
        .clk(clk),
        .rst_n(rst_n),
        .enable(1'b1),
        .serial_in(serial_in),
        .serial_out(serial_out),
        .overflow(overflow),
        .frame_error(frame_error)
    );

    task send_uart(input [7:0] data);
        integer bit_idx;
        begin
            serial_in = 1'b0;
            repeat (BIT_PERIOD) @(negedge clk);
            for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
                serial_in = data[bit_idx];
                repeat (BIT_PERIOD) @(negedge clk);
            end
            serial_in = 1'b1;
            repeat (BIT_PERIOD) @(negedge clk);
        end
    endtask

    task check_uart(input [7:0] expected);
        integer bit_idx;
        begin
            @(negedge serial_out);
            repeat (BIT_PERIOD / 2) @(posedge clk);
            if (serial_out !== 1'b0)
                $fatal(1, "UART echo start bit was not low");
            for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
                repeat (BIT_PERIOD) @(posedge clk);
                if (serial_out !== expected[bit_idx])
                    $fatal(1, "UART echo bit %0d got %b expected %b",
                           bit_idx, serial_out, expected[bit_idx]);
            end
            repeat (BIT_PERIOD) @(posedge clk);
            if (serial_out !== 1'b1)
                $fatal(1, "UART echo stop bit was not high");
        end
    endtask

    initial begin
        if (BIT_PERIOD < 2 || BIT_PERIOD > 65535)
            $fatal(1, "BIT_PERIOD must be in 2..65535");
        repeat (5) @(negedge clk);
        rst_n = 1'b1;
        @(negedge clk);
        fork
            begin
                send_uart(8'hA6);
                send_uart(8'h59);
            end
            begin
                check_uart(8'hA6);
                check_uart(8'h59);
            end
        join
        if (overflow)
            $fatal(1, "UART echo queue overflowed");
        if (frame_error)
            $fatal(1, "UART receiver reported a frame error");
        $display("PASS UART auto echo: back-to-back 8N1 bytes 0xA6, 0x59 at %0d cycles/bit",
                 BIT_PERIOD);
        $finish;
    end
endmodule
