`timescale 1ns/1ps
module tb_hello_counter;
    reg clk = 0;
    reg rst_n = 0;
    reg en = 0;
    wire [7:0] count;

    hello_counter dut (.clk(clk), .rst_n(rst_n), .en(en), .count(count));
    always #5 clk = ~clk;

    initial begin
        @(posedge clk);
        rst_n = 1;
        en = 1;
        repeat (5) @(posedge clk);
        #1;
        if (count !== 8'd5) begin
            $display("FAIL hello_counter: got %0d expected 5", count);
            $finish(1);
        end
        $display("PASS H1 hello_counter: count = %0d", count);
        $finish;
    end
endmodule
