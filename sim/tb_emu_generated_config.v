`timescale 1ns/1ps
module tb_emu_generated_config;
    reg clk = 0;
    reg rst_n = 0;
    reg ext_wr = 0;
    reg ext_start = 0;
    reg [15:0] ext_addr = 0;
    reg [15:0] ext_data = 0;
    reg [15:0] image [0:49];
    reg [1023:0] memfile;
    wire [7:0] pin_out, pin_oe;
    wire [7:0] pin_in = (pin_oe[0] && pin_out[0]) ? 8'h02 : 8'h00;
    wire miso, running, error;
    wire [15:0] dbg_data;
    reg [3:0] dbg_idx = 0;
    integer i;

    always #10 clk = ~clk;

    emu_top #(.USE_EXTERNAL_HOST(1), .PROG_DEPTH(128)) dut (
        .clk(clk), .rst_n(rst_n), .pin_in(pin_in),
        .pin_out(pin_out), .pin_oe(pin_oe),
        .spi_sck(1'b0), .spi_mosi(1'b0), .spi_miso(miso), .spi_cs_n(1'b1),
        .ext_host_wr_en(ext_wr), .ext_host_wr_addr(ext_addr), .ext_host_wr_data(ext_data),
        .ext_host_start(ext_start), .ext_host_prog_len(16'd0),
        .cpu_running(running), .cpu_error(error),
        .dbg_reg_idx(dbg_idx), .dbg_reg_data(dbg_data)
    );

    initial begin
        if (!$value$plusargs("program=%s", memfile)) begin
            $display("FAIL missing +program=<memfile>"); $fatal(1);
        end
        $readmemh(memfile, image);
        // Exercise the board host write path rather than preloading RAM directly.
        rst_n = 0;
        repeat (4) @(negedge clk);
        rst_n = 1;
        repeat (4) @(negedge clk);
        for (i = 0; i < 50; i = i + 1) begin
            if (^image[i] !== 1'bx) begin
                ext_wr = 1; ext_addr = i; ext_data = image[i];
                @(negedge clk);
            end
        end
        ext_wr = 0;
        ext_start = 1;
        @(negedge clk);
        ext_start = 0;
        i = 0;
        while (running && i < 1000) begin @(negedge clk); i = i + 1; end
        if (i >= 1000) begin $display("FAIL generated program timeout"); $fatal(1); end
        if (dut.u_timers.tuning_word[0] !== 24'h009701) begin
            $display("FAIL timer tuning = %h", dut.u_timers.tuning_word[0]); $fatal(1);
        end
        if (dut.u_timers.mode[0] !== 8'h03) begin
            $display("FAIL timer mode = %h", dut.u_timers.mode[0]); $fatal(1);
        end
        if (dut.u_pin_matrix.pin_dir !== 8'h01 || dut.u_pin_matrix.pin_sel[0] !== 4'h0) begin
            $display("FAIL pin config dir=%h sel0=%h", dut.u_pin_matrix.pin_dir, dut.u_pin_matrix.pin_sel[0]); $fatal(1);
        end
        dbg_idx = 5;
        #1;
        if (dbg_data[1] !== 1'b0) begin
            $display("FAIL low request sample should deassert ack: %h", dbg_data); $fatal(1);
        end
        dbg_idx = 6;
        #1;
        if (pin_oe[0] !== 1'b1 || pin_out[0] !== 1'b1 || dbg_data[1] !== 1'b1) begin
            $display("FAIL high request sample should assert ack: req=%b oe=%b sampled=%h", pin_out[0], pin_oe[0], dbg_data); $fatal(1);
        end
        $display("PASS generated Model Record program configured emu_top and completed GPIO low/high request/ack");
        $finish;
    end
endmodule
