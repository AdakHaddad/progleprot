`timescale 1ns/1ps
module IOBUF(input wire I, input wire T, output wire O, inout wire IO);
    assign IO=T ? 1'bz : I;
    assign O=IO;
endmodule
module tb_basys3_i2s_uart;
    reg clk_100mhz=0, btn0=1, uart_rx=1;
    reg [15:0] sw=0;
    tri [7:0] ja, jb;
    wire [15:0] led;
    wire uart_tx;
    reg bck=0, ws=0, din=0;
    integer divider=0, bit_index=0;
    assign jb = {bck,1'b0,ws,1'b0,din,3'b000};
    always #5 clk_100mhz=~clk_100mhz;
    always @(negedge clk_100mhz) begin
        if (divider == 31) begin
            divider=0;
            bck=~bck;
            if (!bck) begin
                bit_index=(bit_index+1)%32;
                ws=(bit_index>=16);
                din=(16'h4000 >> (15-(bit_index%16))) & 1;
            end
        end else divider=divider+1;
    end
    basys3_protocol_emu dut (.clk_100mhz(clk_100mhz),.btn0(btn0),.sw(sw),
        .led(led),.ja(ja),.jb(jb),.uart_rx(uart_rx),.uart_tx(uart_tx));
    task uart_bit(input value);
        begin uart_rx=value; repeat (868) @(posedge clk_100mhz); end
    endtask
    task uart_byte(input [7:0] value);
        integer b;
        begin
            uart_bit(0);
            for (b=0;b<8;b=b+1) uart_bit(value[b]);
            uart_bit(1);
        end
    endtask
    task receive_byte(output [7:0] value);
        integer b;
        begin
            @(negedge uart_tx); repeat (1302) @(posedge clk_100mhz);
            for (b=0;b<8;b=b+1) begin
                value[b]=uart_tx; repeat (868) @(posedge clk_100mhz);
            end
        end
    endtask
    reg [7:0] hi,lo;
    reg [15:0] expected;
    integer idx;
    initial begin
        repeat (10) @(posedge clk_100mhz); btn0=0;
        // Observe BCK on JB8, WS on JB6, DIN on JB4.
        uart_byte(8'h05); uart_byte(8'h01); uart_byte(8'heb);
        wait (dut.u_i2s_capture.done);
        if (dut.i2s_roles !== {3'd7,3'd5,3'd3})
            $fatal(1,"incorrect role routing %h",dut.i2s_roles);
        for (idx=0;idx<4;idx=idx+1) begin
            case (idx)
                0: expected=dut.u_i2s_capture.words[0];
                1: expected=16'h80ff; // status: done and 255 stored edges
                2: expected=dut.u_i2s_capture.span[15:0];
                3: expected=dut.u_i2s_capture.words[31];
            endcase
            fork
                begin
                    uart_byte(8'h06); uart_byte(0);
                    uart_byte(idx==0 ? 0 : idx==1 ? 32 : idx==2 ? 33 : 31);
                end
                begin receive_byte(hi); receive_byte(lo); end
            join
            if ({hi,lo} !== expected)
                $fatal(1,"read %0d got %h expected %h",idx,{hi,lo},expected);
        end
        if (dut.u_i2s_capture.span < 8150 || dut.u_i2s_capture.span > 8170)
            $fatal(1,"incorrect span %0d",dut.u_i2s_capture.span);
        $display("PASS Basys3 I2S role selection, capture, timing and UART readout");
        $finish;
    end
    initial begin #3000000; $fatal(1,"timeout"); end
endmodule
