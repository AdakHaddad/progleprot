`timescale 1ns/1ps
module tb_host_if;
    reg clk = 0, rst_n = 0;
    reg spi_sck = 0, spi_mosi = 0, spi_cs_n = 1; // Mode 0: CPOL=0, idle low
    wire spi_miso;
    wire ram_wr_en;
    wire [7:0] ram_wr_addr;
    wire [31:0] ram_wr_data;
    wire seq_start;
    wire [7:0] seq_prog_len;
    wire [1:0] host_state;

    host_if #(
        .ADDR_W(8),
        .DATA_W(32)
    ) dut (
        .clk(clk), .rst_n(rst_n),
        .spi_sck(spi_sck), .spi_mosi(spi_mosi), .spi_miso(spi_miso), .spi_cs_n(spi_cs_n),
        .ram_wr_en(ram_wr_en), .ram_wr_addr(ram_wr_addr), .ram_wr_data(ram_wr_data),
        .seq_start(seq_start), .seq_prog_len(seq_prog_len), .host_state(host_state)
    );

    always #10 clk = ~clk; // 50 MHz (20 ns period)

    integer errors = 0;
    reg saw_wr = 0;
    reg [7:0] cap_addr = 0;
    reg [31:0] cap_data = 0;
    reg saw_start = 0;

    always @(posedge clk) begin
        if (ram_wr_en) begin
            saw_wr <= 1'b1;
            cap_addr <= ram_wr_addr;
            cap_data <= ram_wr_data;
        end
        if (seq_start) begin
            saw_start <= 1'b1;
        end
    end

    function [63:0] make_cmd(input [31:0] data, input [15:0] addr, input [7:0] cmd);
        make_cmd = {data, addr, cmd, 8'h00};
    endfunction

    // SPI Mode 0: SCK idles low, MOSI changes `mosi_delay_ns` after SCK falling edge, sampled on rising edge
    task send_spi_mode0(input [63:0] cmd, input integer mosi_delay_ns);
        integer i;
        begin
            repeat (6) @(posedge clk);
            spi_cs_n = 0;
            repeat (6) @(posedge clk);
            for (i = 63; i >= 0; i = i - 1) begin
                if (mosi_delay_ns > 0) #(mosi_delay_ns);
                spi_mosi = cmd[i];
                repeat (4) @(posedge clk);
                spi_sck = 1; // rising edge samples MOSI
                repeat (4) @(posedge clk);
                spi_sck = 0; // falling edge
            end
            repeat (8) @(posedge clk); // allow 64th bit to reach S_EXECUTE before CS rises
            spi_cs_n = 1;
            repeat (8) @(posedge clk);
        end
    endtask

    task check_write(input [7:0] addr, input [31:0] data, input integer dly_ns);
        begin
            saw_wr = 0;
            send_spi_mode0(make_cmd(data, {8'h00, addr}, 8'h01), dly_ns);
            if (!saw_wr || cap_addr !== addr || cap_data !== data) begin
                $display("FAIL Mode0 WRITE (dly=%0dns): saw=%b addr=0x%02x (exp 0x%02x) data=0x%08x (exp 0x%08x)",
                         dly_ns, saw_wr, cap_addr, addr, cap_data, data);
                errors = errors + 1;
            end else begin
                $display("PASS Mode0 WRITE (dly=%0dns): addr=0x%02x data=0x%08x", dly_ns, cap_addr, cap_data);
            end
        end
    endtask

    initial begin
        rst_n = 1; #1; rst_n = 0;
        repeat (4) @(posedge clk);
        rst_n = 1;
        repeat (4) @(posedge clk);

        // Test MOSI changing 0, 2, and 5 ns after SCK falling edge
        check_write(8'h05, 32'hDEADBEEF, 0);
        check_write(8'h06, 32'h12345678, 2);
        check_write(8'h07, 32'hA55A0F0F, 5);

        // Test RUN (0x03) with length=6
        saw_start = 0;
        send_spi_mode0(make_cmd(32'h00000006, 16'h0006, 8'h03), 2);
        if (!saw_start || seq_prog_len !== 8'd6) begin
            $display("FAIL Mode0 RUN: saw_start=%b len=%0d (exp 6)", saw_start, seq_prog_len);
            errors = errors + 1;
        end else begin
            $display("PASS Mode0 RUN: seq_start pulsed, seq_prog_len=%0d", seq_prog_len);
        end

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("FAILED with %0d errors", errors);
        $finish;
    end
endmodule
