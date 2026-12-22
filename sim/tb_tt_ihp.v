`timescale 1ns/1ps
module tb_tt_ihp;
    reg clk = 0;
    reg rst_n = 0;
    reg ena = 1;
    reg [7:0] ui_in = 8'hFF;
    reg [7:0] uio_in = 8'h04; // CS_N = 1
    wire [7:0] uo_out, uio_out, uio_oe;

    always #10 clk = ~clk; // 50 MHz

    tt_um_protocol_emu dut (
        .ui_in(ui_in), .uo_out(uo_out),
        .uio_in(uio_in), .uio_out(uio_out), .uio_oe(uio_oe),
        .ena(ena), .clk(clk), .rst_n(rst_n)
    );

    task send_uart_ui0(input [7:0] data, input integer bit_cyc);
        integer b;
        begin
            @(negedge clk);
            ui_in[0] = 1'b0; repeat (bit_cyc) @(negedge clk);
            for (b = 0; b < 8; b = b + 1) begin
                ui_in[0] = data[b];
                repeat (bit_cyc) @(negedge clk);
            end
            ui_in[0] = 1'b1; repeat (bit_cyc * 3) @(negedge clk);
        end
    endtask

    initial begin
        rst_n = 1; #1; rst_n = 0; repeat (4) @(posedge clk); rst_n = 1;
        repeat (20) @(posedge clk);

        if (uio_oe !== 8'b0111_1000) begin
            $display("FAIL uio_oe: got 0x%02x expected 0x78", uio_oe);
            $finish(1);
        end

        send_uart_ui0(8'h55, 100);
        send_uart_ui0(8'hA3, 100);
        repeat (66000) @(posedge clk);

        if (uio_out[6] !== 1'b1) begin
            $display("FAIL TT DISC_VALID (uio_out[6]): got %b (uio_out=0x%02x)", uio_out[6], uio_out);
            $finish(1);
        end
        $display("PASS TT IHP wrapper: uio_oe=0x%02x disc_valid=%b cpu_run=%b cpu_err=%b",
                 uio_oe, uio_out[6], uio_out[4], uio_out[5]);
        $finish;
    end
endmodule
