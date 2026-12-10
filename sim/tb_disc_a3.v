`timescale 1ns/1ps
module tb_disc_a3;
    reg clk = 0;
    reg rst_n = 0;
    always #5 clk = ~clk;

    reg        clear = 0;
    reg        ci_eval = 0;
    reg        pr_eval = 0;
    reg [7:0]  pins_in = 8'h00;
    reg [15:0] bit_period_cycles = 16'd12;
    reg [7:0]  af_frames_ok = 8'd0;
    reg [7:0]  af_frames_err = 8'd0;
    reg [2:0]  mr_rd_idx = 3'd0;

    wire       ci_done, ci_valid, ci_sample_edge, ci_amb_clk, ci_amb_edge;
    wire [2:0] ci_clk_pin;
    wire [7:0] ci_active;

    clock_infer u_ci (
        .clk(clk), .rst_n(rst_n), .pins_in(pins_in),
        .clear(clear), .eval_start(ci_eval),
        .done(ci_done), .valid(ci_valid), .clk_pin(ci_clk_pin),
        .sample_edge(ci_sample_edge), .ambig_clk(ci_amb_clk),
        .ambig_edge(ci_amb_edge), .active_pins(ci_active)
    );

    wire       pr_done, pr_valid, pr_unknown, pr_sel_hi;
    wire [1:0] pr_link_class;
    wire [3:0] pr_conf, pr_pclk, pr_pmosi, pr_pmiso, pr_psel;
    wire [7:0] pr_ambig;
    wire [2:0] pr_ndat;
    wire [15:0] pr_mr_data;

    pin_role_infer u_pr (
        .clk(clk), .rst_n(rst_n), .clear(clear), .eval_start(pr_eval),
        .pins_in(pins_in),
        .ci_valid(ci_valid), .ci_clk_pin(ci_clk_pin),
        .ci_sample_edge(ci_sample_edge), .ci_ambig_clk(ci_amb_clk),
        .ci_ambig_edge(ci_amb_edge), .ci_active_pins(ci_active),
        .bit_period_cycles(bit_period_cycles),
        .af_frames_ok(af_frames_ok), .af_frames_err(af_frames_err),
        .mr_rd_idx(mr_rd_idx),
        .done(pr_done), .valid(pr_valid), .unknown(pr_unknown),
        .link_class(pr_link_class), .confidence(pr_conf),
        .ambig_flags(pr_ambig), .pin_clk(pr_pclk),
        .pin_tx_mosi(pr_pmosi), .pin_rx_miso(pr_pmiso), .pin_sel(pr_psel),
        .sel_active_high(pr_sel_hi), .n_data_pins(pr_ndat),
        .mr_rd_data(pr_mr_data)
    );

    integer b, errors = 0;
    reg [7:0] spi_byte = 8'hB4;

    initial begin
        rst_n = 1; #1; rst_n = 0; repeat (2) @(posedge clk); rst_n = 1;
        repeat (3) @(posedge clk);

        // SPI trace: SCK=2, MOSI=5, CS_N=7
        pins_in = 8'b1000_0000; repeat (8) @(posedge clk);
        for (b = 7; b >= 0; b = b - 1) begin
            pins_in = (0 << 2) | (spi_byte[b] << 5); repeat (6) @(posedge clk);
            pins_in = (1 << 2) | (spi_byte[b] << 5); repeat (6) @(posedge clk);
        end
        pins_in = 8'b1000_0000; repeat (8) @(posedge clk);

        ci_eval = 1; @(posedge clk); ci_eval = 0; @(posedge clk);
        pr_eval = 1; @(posedge clk); pr_eval = 0; @(posedge clk);

        if (!pr_valid || pr_unknown || pr_link_class !== 2'd2 ||
            pr_pclk !== 4'hA || pr_pmosi !== 4'hD || pr_psel !== 4'hF || pr_sel_hi) begin
            $display("FAIL A3 SPI: valid=%b unk=%b cls=%0d clk=0x%x mosi=0x%x sel=0x%x",
                     pr_valid, pr_unknown, pr_link_class, pr_pclk, pr_pmosi, pr_psel);
            errors = errors + 1;
        end else begin
            mr_rd_idx = 3'd4; #1;
            $display("PASS A3 SPI: clk=2 mosi=5 sel=7 (active_low) mr_w4=0x%04x", pr_mr_data);
        end

        if (errors == 0) $display("ALL TESTS PASSED");
        else $display("FAILED with %0d errors", errors);
        $finish;
    end
endmodule
