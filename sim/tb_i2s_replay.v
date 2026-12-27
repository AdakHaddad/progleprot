`timescale 1ns/1ps
module tb_i2s_replay;
    reg clk = 0;
    reg rst_n = 0;
    reg ext_wr = 0;
    reg ext_start = 0;
    reg [15:0] ext_addr = 0;
    reg [15:0] ext_data = 0;
    reg [15:0] image [0:127];
    reg [1023:0] memfile;
    wire [7:0] pin_out, pin_oe;
    wire [7:0] pin_in = 8'h00;
    wire miso, running, error;
    wire [15:0] dbg_data;
    reg [3:0] dbg_idx = 0;
    integer i;
    integer bck_edges = 0;
    integer lck_edges = 0;
    integer din_edges = 0;
    integer decoded_words = 0;
    integer invalid_words = 0;
    integer decode_bits = 0;
    integer sign_changes = 0;
    reg sign_seen = 0, last_sign = 0;
    reg decode_ws = 0;
    reg decode_synced = 0;
    reg [15:0] decode_word = 16'h0000;

    always #10 clk = ~clk;
    always @(posedge pin_out[0]) if (pin_oe[0]) bck_edges = bck_edges + 1;
    always @(posedge pin_out[1]) if (pin_oe[1]) lck_edges = lck_edges + 1;
    always @(posedge pin_out[2]) if (pin_oe[2]) din_edges = din_edges + 1;

    // Decode the pin-level stream as an I2S receiver would: DIN is sampled on
    // BCK rising edges, with the WS transition separating 16-bit channel words.
    always @(posedge pin_out[0]) begin
        if (pin_oe[0]) begin
            #1;
            if (pin_oe[1] && pin_oe[2]) begin
                if (pin_out[1] !== decode_ws) begin
                    // At the WS transition the sampled bit completes the
                    // previous word. The next rising edge samples the MSB.
                    if (decode_synced) begin
                        decode_word = {decode_word[14:0], pin_out[2]};
                        if (decode_bits != 15 ||
                            (decode_word !== 16'h4000 && decode_word !== 16'hC000))
                            invalid_words = invalid_words + 1;
                        if (sign_seen && decode_word[15] != last_sign)
                            sign_changes = sign_changes + 1;
                        last_sign = decode_word[15];
                        sign_seen = 1;
                        decoded_words = decoded_words + 1;
                    end
                    decode_ws = pin_out[1];
                    decode_synced = 1;
                    decode_bits = 0;
                    decode_word = 16'h0000;
                end else if (decode_synced) begin
                    decode_word = {decode_word[14:0], pin_out[2]};
                    decode_bits = decode_bits + 1;
                end
            end
        end
    end

    emu_top #(.USE_EXTERNAL_HOST(1), .ENABLE_DISCOVERY(0), .PROG_DEPTH(128)) dut (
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
        $readmemh(memfile, image, 0, 49);
        repeat (4) @(negedge clk);
        rst_n = 1;
        repeat (4) @(negedge clk);
        for (i = 0; i < 128; i = i + 1) begin
            if (^image[i] !== 1'bx) begin
                ext_wr = 1;
                ext_addr = i;
                ext_data = image[i];
                @(negedge clk);
            end
        end
        ext_wr = 0;
        ext_start = 1;
        @(negedge clk);
        ext_start = 0;
        wait (dut.u_timers.mode[0] == 8'h03 &&
              dut.u_timers.mode[1] == 8'h09 &&
              dut.u_timers.mode[2] == 8'h08);
        wait (dut.u_pin_matrix.pin_dir[2:0] == 3'b111);
        repeat (150000) @(negedge clk); // 3 ms at 50 MHz
        if (error) begin $display("FAIL CPU error"); $fatal(1); end
        if (dut.u_timers.tuning_word[0] != (dut.u_timers.tuning_word[1] << 5)) begin
            $display("FAIL incoherent BCK/LRCK tuning"); $fatal(1);
        end
        if (dut.u_timers.tuning_word[2] < 24'd595 ||
            dut.u_timers.tuning_word[2] > 24'd607) begin
            $display("FAIL replay tone phase increment %h", dut.u_timers.tuning_word[2]);
            $fatal(1);
        end
        if (dut.u_pin_matrix.pin_sel[0] !== 4'h1 ||
            dut.u_pin_matrix.pin_sel[1] !== 4'h2 ||
            dut.u_pin_matrix.pin_sel[2] !== 4'h3 || pin_oe[2:0] !== 3'b111) begin
            $display("FAIL I2S routes sel=%h/%h/%h oe=%b",
                     dut.u_pin_matrix.pin_sel[0], dut.u_pin_matrix.pin_sel[1],
                     dut.u_pin_matrix.pin_sel[2], pin_oe[2:0]);
            $fatal(1);
        end
        if (bck_edges < 4600 || bck_edges > 4615 ||
            lck_edges < 142 || lck_edges > 146 || din_edges < 100 ||
            decoded_words < 270 || invalid_words != 0 ||
            sign_changes < 2 || sign_changes > 4) begin
            $display("FAIL edges over 3 ms: BCK=%0d LCK=%0d DIN=%0d",
                     bck_edges, lck_edges, din_edges);
            $display("FAIL I2S decode: words=%0d invalid=%0d",
                     decoded_words, invalid_words);
            $fatal(1);
        end
        $display("PASS PCM5102A framed I2S: BCK=%0d LCK=%0d DIN=%0d edges, decoded=%0d words/3 ms",
                 bck_edges, lck_edges, din_edges, decoded_words);
        $finish;
    end

    initial begin
        #10000000;
        $display("FAIL I2S testbench timeout");
        $fatal(1);
    end
endmodule
