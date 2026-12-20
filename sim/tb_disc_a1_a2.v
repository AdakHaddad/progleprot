`timescale 1ns/1ps
module tb_disc_a1_a2;
    reg clk = 0;
    reg rst_n = 0;
    always #5 clk = ~clk;

    // --- A1: async_framer ---
    reg        af_sig = 1;
    reg        af_clear = 0;
    reg [15:0] af_period = 16'd20;
    reg [3:0]  af_wbm1 = 4'd7;
    reg        af_par_en = 0;
    reg        af_par_odd = 0;
    reg        af_stop2 = 0;
    reg        af_msb = 0;
    wire       af_valid, af_err;
    wire [15:0] af_data;
    wire [7:0] af_ok_cnt, af_err_cnt;

    async_framer u_af (
        .clk(clk), .rst_n(rst_n), .signal_in(af_sig), .clear(af_clear),
        .bit_period(af_period), .word_bits_m1(af_wbm1),
        .parity_en(af_par_en), .parity_odd(af_par_odd),
        .stop_bits_2(af_stop2), .msb_first(af_msb),
        .word_valid(af_valid), .word_data(af_data),
        .frame_err(af_err), .frames_ok(af_ok_cnt), .frames_err(af_err_cnt)
    );

    // --- A2: clock_infer ---
    reg [7:0]  ci_pins = 8'h00;
    reg        ci_clear = 0;
    reg        ci_eval = 0;
    wire       ci_done, ci_valid, ci_sample_edge, ci_amb_clk, ci_amb_edge;
    wire [2:0] ci_clk_pin;
    wire [7:0] ci_active;

    clock_infer u_ci (
        .clk(clk), .rst_n(rst_n), .pins_in(ci_pins),
        .clear(ci_clear), .eval_start(ci_eval),
        .done(ci_done), .valid(ci_valid), .clk_pin(ci_clk_pin),
        .sample_edge(ci_sample_edge), .ambig_clk(ci_amb_clk),
        .ambig_edge(ci_amb_edge), .active_pins(ci_active)
    );

    integer errors = 0;
    reg [15:0] last_word;
    integer word_cnt;

    always @(posedge clk) begin
        if (af_valid) begin
            last_word <= af_data;
            word_cnt <= word_cnt + 1;
        end
    end

    task send_async(input [15:0] val, input integer wbits, input integer stopb, input integer period);
        integer b;
        begin
            af_sig = 0; repeat (period) @(posedge clk); // start
            for (b = 0; b < wbits; b = b + 1) begin
                af_sig = val[b];
                repeat (period) @(posedge clk);
            end
            af_sig = 1; repeat (period * stopb) @(posedge clk); // stop
            repeat (period) @(posedge clk); // idle
        end
    endtask

    task run_spi(input integer cpha);
        integer b;
        reg [7:0] data;
        reg bit_v;
        begin
            data = 8'hB4;
            ci_pins = 8'b1000_0000; // CS_N=1, SCK=0, MOSI=0
            repeat (10) @(posedge clk);
            for (b = 7; b >= 0; b = b - 1) begin
                bit_v = data[b];
                if (cpha == 0) begin
                    ci_pins = (0 << 2) | (bit_v << 5);
                    repeat (6) @(posedge clk);
                    ci_pins = (1 << 2) | (bit_v << 5);
                    repeat (6) @(posedge clk);
                end else begin
                    ci_pins = (1 << 2) | (bit_v << 5);
                    repeat (6) @(posedge clk);
                    ci_pins = (0 << 2) | (bit_v << 5);
                    repeat (6) @(posedge clk);
                end
            end
            ci_pins = 8'b1000_0000;
            repeat (10) @(posedge clk);
            ci_eval = 1; @(posedge clk); ci_eval = 0;
            repeat (2) @(posedge clk);
        end
    endtask

    initial begin
        word_cnt = 0;
        last_word = 0;
        rst_n = 1;
        #1;
        rst_n = 0;
        #1;
        // Verify async reset outputs immediately
        if (af_valid !== 1'b0 || af_data !== 16'd0 || af_err !== 1'b0 || af_ok_cnt !== 8'd0 || af_err_cnt !== 8'd0) begin
            $display("FAIL A1 reset outputs: v=%b d=0x%04x e=%b ok=%0d err=%0d", af_valid, af_data, af_err, af_ok_cnt, af_err_cnt);
            errors = errors + 1;
        end
        if (ci_done !== 1'b0 || ci_valid !== 1'b0 || ci_clk_pin !== 3'd0 || ci_sample_edge !== 1'b0 || ci_active !== 8'd0) begin
            $display("FAIL A2 reset outputs: d=%b v=%b clk=%0d edge=%b act=0x%02x", ci_done, ci_valid, ci_clk_pin, ci_sample_edge, ci_active);
            errors = errors + 1;
        end
        repeat (2) @(posedge clk);
        rst_n = 1;
        repeat (5) @(posedge clk);

        // Test A1: 8N1
        send_async(16'h005A, 8, 1, 20);
        if (last_word !== 16'h005A || af_ok_cnt !== 1) begin
            $display("FAIL A1 8N1: got 0x%04x ok=%0d", last_word, af_ok_cnt);
            errors = errors + 1;
        end else begin
            $display("PASS A1 8N1: decoded 0x%04x", last_word);
        end

        // Test A1: 9N2
        af_clear = 1; @(posedge clk); af_clear = 0;
        af_wbm1 = 4'd8; af_stop2 = 1;
        send_async(16'h01A3, 9, 2, 20);
        if (last_word !== 16'h01A3 || af_ok_cnt !== 1) begin
            $display("FAIL A1 9N2: got 0x%04x ok=%0d", last_word, af_ok_cnt);
            errors = errors + 1;
        end else begin
            $display("PASS A1 9N2: decoded 0x%04x", last_word);
        end

        // Test A2: SPI CPHA=0
        run_spi(0);
        if (!ci_valid || ci_clk_pin !== 3'd2 || ci_sample_edge !== 1'b0 || ci_amb_clk) begin
            $display("FAIL A2 CPHA=0: valid=%b clk=%0d edge=%b amb=%b", ci_valid, ci_clk_pin, ci_sample_edge, ci_amb_clk);
            errors = errors + 1;
        end else begin
            $display("PASS A2 CPHA=0: clk_pin=%0d sample_edge=%b active=0x%02x", ci_clk_pin, ci_sample_edge, ci_active);
        end

        // Test A2: SPI CPHA=1
        ci_clear = 1; @(posedge clk); ci_clear = 0;
        run_spi(1);
        if (!ci_valid || ci_clk_pin !== 3'd2 || ci_sample_edge !== 1'b1 || ci_amb_clk) begin
            $display("FAIL A2 CPHA=1: valid=%b clk=%0d edge=%b amb=%b", ci_valid, ci_clk_pin, ci_sample_edge, ci_amb_clk);
            errors = errors + 1;
        end else begin
            $display("PASS A2 CPHA=1: clk_pin=%0d sample_edge=%b active=0x%02x", ci_clk_pin, ci_sample_edge, ci_active);
        end

        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("FAILED with %0d errors", errors);
        $finish;
    end
endmodule
