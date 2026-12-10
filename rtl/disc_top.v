// disc_top: Integrated Protocol Discovery Engine (M1 + A1 + A2 + A3).
// Monitors pin_in[7:0], auto-evaluates after an idle gap (or manual eval_start),
// and exposes the frozen 128-bit (8 x 16-bit) G0 Model Record via mr_rd_idx/mr_rd_data.
module disc_top (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [7:0]  pin_in,
    input  wire        clear,
    input  wire        eval_start,
    input  wire [2:0]  mr_rd_idx,
    output wire [15:0] mr_rd_data,
    output wire        disc_valid,
    output wire        disc_unknown,
    output wire        disc_done
);
    // M1: edge_interval -> log_bucket -> histogram -> peak_detect (on pin_in[0])
    wire        ei_ev, ei_idle, ei_level;
    wire [15:0] ei_interval;
    wire [4:0]  lb_idx;
    wire [4:0]  pk_rd_idx, pk_idx;
    wire [7:0]  hist_rd_data, pk_cnt;
    wire        pk_done, pk_busy;

    edge_interval #(.CNT_W(16)) u_ei (
        .clk(clk), .rst_n(rst_n), .signal_in(pin_in[0]),
        .event_valid(ei_ev), .interval_cycles(ei_interval),
        .idle(ei_idle), .level(ei_level)
    );

    log_bucket #(.W(16), .FRAC(1)) u_lb (
        .x(ei_interval), .idx(lb_idx)
    );

    histogram #(.IDX_W(5), .CNT_W(8)) u_hist (
        .clk(clk), .rst_n(rst_n), .clear(clear),
        .inc_valid(ei_ev), .inc_idx(lb_idx),
        .rd_idx(pk_rd_idx), .rd_data(hist_rd_data)
    );

    // Track minimum observed interval (glitch-filtered >= 4 cycles) & edge count
    reg [15:0] min_interval;
    reg [7:0]  edge_seen_cnt;
    reg        auto_eval_d1, auto_eval_d2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            min_interval  <= 16'd0;
            edge_seen_cnt <= 8'd0;
            auto_eval_d1  <= 1'b0;
            auto_eval_d2  <= 1'b0;
        end else if (clear) begin
            min_interval  <= 16'd0;
            edge_seen_cnt <= 8'd0;
            auto_eval_d1  <= 1'b0;
            auto_eval_d2  <= 1'b0;
        end else begin
            if (ei_ev) begin
                if (edge_seen_cnt != 8'hFF)
                    edge_seen_cnt <= edge_seen_cnt + 8'd1;
                // Skip the first interval after reset (synchronizer settling + initial idle gap)
                if (edge_seen_cnt >= 8'd1 && ei_interval >= 16'd4 &&
                    (min_interval == 16'd0 || ei_interval < min_interval))
                    min_interval <= ei_interval;
            end
            auto_eval_d1 <= eval_start | (ei_idle && (edge_seen_cnt >= 8'd4));
            auto_eval_d2 <= auto_eval_d1;
        end
    end

    peak_detect #(.IDX_W(5), .CNT_W(8)) u_pk (
        .clk(clk), .rst_n(rst_n), .start(auto_eval_d1),
        .rd_idx(pk_rd_idx), .rd_data(hist_rd_data),
        .peak_idx(pk_idx), .peak_count(pk_cnt),
        .done(pk_done), .busy(pk_busy)
    );

    // A1: Generic async framer (on pin_in[0], 8N1 default using min_interval)
    wire        af_valid, af_err;
    wire [15:0] af_data;
    wire [7:0]  af_ok_cnt, af_err_cnt;

    async_framer u_af (
        .clk(clk), .rst_n(rst_n), .signal_in(pin_in[0]), .clear(clear),
        .bit_period(min_interval), .word_bits_m1(4'd7),
        .parity_en(1'b0), .parity_odd(1'b0),
        .stop_bits_2(1'b0), .msb_first(1'b0),
        .word_valid(af_valid), .word_data(af_data),
        .frame_err(af_err), .frames_ok(af_ok_cnt), .frames_err(af_err_cnt)
    );

    // A2: Clock-pin and sample-edge inference across pin_in[7:0]
    wire       ci_done, ci_valid, ci_sample_edge, ci_amb_clk, ci_amb_edge;
    wire [2:0] ci_clk_pin;
    wire [7:0] ci_active;

    clock_infer u_ci (
        .clk(clk), .rst_n(rst_n), .pins_in(pin_in),
        .clear(clear), .eval_start(auto_eval_d1),
        .done(ci_done), .valid(ci_valid), .clk_pin(ci_clk_pin),
        .sample_edge(ci_sample_edge), .ambig_clk(ci_amb_clk),
        .ambig_edge(ci_amb_edge), .active_pins(ci_active)
    );

    // A3: Pin-role discovery + G0 Model Record assembler
    wire [1:0] pr_link_class;
    wire [3:0] pr_conf, pr_pclk, pr_pmosi, pr_pmiso, pr_psel;
    wire [7:0] pr_ambig;
    wire       pr_sel_hi;
    wire [2:0] pr_ndat;

    pin_role_infer u_pr (
        .clk(clk), .rst_n(rst_n), .clear(clear), .eval_start(auto_eval_d2),
        .pins_in(pin_in),
        .ci_valid(ci_valid), .ci_clk_pin(ci_clk_pin),
        .ci_sample_edge(ci_sample_edge), .ci_ambig_clk(ci_amb_clk),
        .ci_ambig_edge(ci_amb_edge), .ci_active_pins(ci_active),
        .bit_period_cycles(min_interval),
        .af_frames_ok(af_ok_cnt), .af_frames_err(af_err_cnt),
        .mr_rd_idx(mr_rd_idx),
        .done(disc_done), .valid(disc_valid), .unknown(disc_unknown),
        .link_class(pr_link_class), .confidence(pr_conf),
        .ambig_flags(pr_ambig), .pin_clk(pr_pclk),
        .pin_tx_mosi(pr_pmosi), .pin_rx_miso(pr_pmiso), .pin_sel(pr_psel),
        .sel_active_high(pr_sel_hi), .n_data_pins(pr_ndat),
        .mr_rd_data(mr_rd_data)
    );
endmodule
