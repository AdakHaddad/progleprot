`timescale 1ns/1ps
module tb_c4_closed_loop;
    reg clk = 0;
    reg rst_n = 0;
    always #10 clk = ~clk; // 50 MHz

    reg  [7:0] pin_in = 8'hFF;
    wire [7:0] pin_out, pin_oe;
    wire       spi_miso, cpu_running, cpu_error;
    reg  [3:0] dbg_reg_idx = 4'h8;
    wire [15:0] dbg_reg_data;

    emu_top u_dut (
        .clk(clk), .rst_n(rst_n),
        .pin_in(pin_in), .pin_out(pin_out), .pin_oe(pin_oe),
        .spi_sck(1'b0), .spi_mosi(1'b0), .spi_miso(spi_miso), .spi_cs_n(1'b1),
        .cpu_running(cpu_running), .cpu_error(cpu_error),
        .dbg_reg_idx(dbg_reg_idx), .dbg_reg_data(dbg_reg_data)
    );

    task send_uart_pin0(input [7:0] data, input integer bit_cyc);
        integer b;
        begin
            @(negedge clk);
            pin_in[0] = 1'b0; repeat (bit_cyc) @(negedge clk);
            for (b = 0; b < 8; b = b + 1) begin
                pin_in[0] = data[b];
                repeat (bit_cyc) @(negedge clk);
            end
            pin_in[0] = 1'b1; repeat (bit_cyc * 3) @(negedge clk);
        end
    endtask

    reg [15:0] mr [0:7];
    integer w, errors = 0;

    initial begin
        rst_n = 1; #1; rst_n = 0; repeat (4) @(posedge clk); rst_n = 1;
        repeat (20) @(posedge clk);

        // Send 3 UART 8N1 bytes at 100 cycles/bit (500 kbps @ 50 MHz)
        send_uart_pin0(8'h55, 100);
        send_uart_pin0(8'hA3, 100);
        send_uart_pin0(8'h3C, 100);

        // Wait for edge_interval idle timeout (65536 cycles) -> auto_eval
        repeat (66000) @(posedge clk);

        for (w = 0; w < 8; w = w + 1) begin
            dbg_reg_idx = 4'h8 | w[3:0];
            #1;
            mr[w] = dbg_reg_data;
            $display("MR[%0d] = 0x%04x", w, mr[w]);
        end

        // Word 0: valid=1 [15], unknown=0 [14], link_class=1 [13:12] -> 0x9xxx
        if (mr[0][15] !== 1'b1 || mr[0][14] !== 1'b0 || mr[0][13:12] !== 2'd1) begin
            $display("FAIL MR[0] header: 0x%04x", mr[0]);
            errors = errors + 1;
        end
        // Word 1: bit_period_cycles == 100
        if (mr[1] !== 16'd100) begin
            $display("FAIL MR[1] bit_period: got %0d expected 100", mr[1]);
            errors = errors + 1;
        end
        // Word 4: pin_tx_mosi [11:8] == 4'h8 (valid, pin 0)
        if (mr[4][11:8] !== 4'h8) begin
            $display("FAIL MR[4] pin_tx_mosi: got 0x%x expected 0x8", mr[4][11:8]);
            errors = errors + 1;
        end
        // Word 7: frames_seen [15:8] >= 1
        if (mr[7][15:8] < 8'd1) begin
            $display("FAIL MR[7] frames_seen: got %0d", mr[7][15:8]);
            errors = errors + 1;
        end

        if (errors == 0)
            $display("PASS C4 closed-loop emu_top + disc_top: UART discovered & read via dbg_reg_idx[8..15]");
        else
            $display("FAILED with %0d errors", errors);
        $finish;
    end
endmodule
