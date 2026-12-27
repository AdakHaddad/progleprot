`timescale 1ns/1ps
module IOBUF(input wire I, input wire T, output wire O, inout wire IO);
    assign IO = T ? 1'bz : I;
    assign O = IO;
endmodule

module tb_basys3_discovery;
    reg clk_100mhz = 0, btn0 = 1, uart_rx = 1;
    reg [15:0] sw = 0;
    reg [7:0] stimulus = 8'hff;
    tri [7:0] ja, jb;
    wire [15:0] led;
    wire uart_tx;
    assign jb = stimulus;
    always #5 clk_100mhz = ~clk_100mhz;
    basys3_protocol_emu #(.DISC_CAPTURE_CYCLES(10000)) dut (
        .clk_100mhz(clk_100mhz), .btn0(btn0), .sw(sw), .led(led),
        .ja(ja), .jb(jb), .uart_rx(uart_rx), .uart_tx(uart_tx)
    );
    task uart_bit(input value);
        begin uart_rx = value; repeat (868) @(posedge clk_100mhz); end
    endtask
    task uart_byte(input [7:0] value);
        integer b;
        begin
            uart_bit(0);
            for (b=0; b<8; b=b+1) uart_bit(value[b]);
            uart_bit(1);
        end
    endtask
    task stimulus_byte(input [7:0] value);
        integer b;
        begin
            @(negedge dut.clk);
            stimulus[0] = 0; repeat (100) @(negedge dut.clk);
            for (b=0; b<8; b=b+1) begin
                stimulus[0] = value[b]; repeat (100) @(negedge dut.clk);
            end
            stimulus[0] = 1; repeat (100) @(negedge dut.clk);
        end
    endtask
    task receive_byte(output [7:0] value);
        integer b;
        begin
            @(negedge uart_tx);
            repeat (1302) @(posedge clk_100mhz);
            for (b=0; b<8; b=b+1) begin
                value[b] = uart_tx;
                repeat (868) @(posedge clk_100mhz);
            end
        end
    endtask
    reg [7:0] hi, lo;
    reg [15:0] words [0:7];
    integer idx, record_file;
    reg [1023:0] record_path;
    initial begin
        repeat (10) @(posedge clk_100mhz);
        btn0 = 0;
        fork
            begin uart_byte(8'h04); uart_byte(0); uart_byte(0); end
            begin
                @(posedge dut.disc_clear);
                repeat (20) @(negedge dut.clk);
                stimulus_byte(8'h55);
                stimulus_byte(8'ha3);
                stimulus_byte(8'h3c);
            end
        join
        wait (dut.disc_eval);
        repeat (100) @(posedge dut.clk);
        if (!dut.board_disc_valid || dut.board_disc_unknown)
            $fatal(1, "discovery did not produce a valid model");
        for (idx=0; idx<8; idx=idx+1) begin
            sw[3:0] = 8 + idx;
            fork
                begin uart_byte(8'h03); uart_byte(0); uart_byte(8+idx); end
                begin receive_byte(hi); receive_byte(lo); end
            join
            words[idx] = {hi,lo};
            if (words[idx] !== dut.board_disc_data)
                $fatal(1, "UART model word %0d mismatch got %h expected %h",
                       idx, words[idx], dut.board_disc_data);
        end
        if (!words[0][15] || words[0][14] || words[0][13:12] != 1 ||
            words[1] != 50)
            $fatal(1, "unexpected UART discovery header %h period %d", words[0], words[1]);
        if ($value$plusargs("record=%s", record_path)) begin
            record_file = $fopen(record_path, "w");
            if (!record_file) $fatal(1, "cannot open record file");
            for (idx=0; idx<8; idx=idx+1) $fwrite(record_file, "%04h ", words[idx]);
            $fwrite(record_file, "\n");
            $fclose(record_file);
        end
        $display("PASS Basys3 capture, physical JB input and UART Model Record readout");
        $finish;
    end
    initial begin #1000000000; $fatal(1, "timeout"); end
endmodule
