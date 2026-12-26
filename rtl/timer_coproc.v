/*
 * timer_coproc: 8-channel timer coprocessor with NCO frequency synthesis.
 * Each channel: 24-bit NCO, 16-bit counter, capture, compare, events.
 * Memory-mapped at 0xF000-0xF07F (8 timers × 16 bytes = 128 bytes, 7 bits)
 * Address mapping: wr_addr[6:4] = timer index (0-7), wr_addr[3:0] = register offset
 */
module timer_coproc #(
    parameter NUM_TIMERS = 8
) (
    input  wire                    clk,
    input  wire                    rst_n,
    // Memory-mapped interface - 7 bits for 128 bytes (8 timers × 16 bytes)
    input  wire                    wr_en,
    input  wire [6:0]              wr_addr,
    input  wire [15:0]             wr_data,
    output reg  [15:0]             rd_data,
    // Pin event inputs (from pin matrix)
    input  wire [NUM_TIMERS-1:0]   pin_rise,
    input  wire [NUM_TIMERS-1:0]   pin_fall,
    // NCO clock outputs (to pin matrix)
    output reg [NUM_TIMERS-1:0]    nco_clk_out,
    // Event outputs (to CPU WAITE)
    output reg [NUM_TIMERS-1:0]    timer_event
);

    // Register offsets per timer (4 bits: 16 bytes per timer = 8 registers × 2 bytes)
    localparam REG_TUNING   = 4'h0; // 24-bit: [1:0] + next reg
    localparam REG_TUNING_H = 4'h1; // 24-bit high 16 bits
    localparam REG_COUNTER  = 4'h2; // 16-bit
    localparam REG_CAPTURE  = 4'h3; // 16-bit
    localparam REG_COMPARE  = 4'h4; // 16-bit
    localparam REG_MODE     = 4'h5; // 8-bit
    localparam REG_EV_EN    = 4'h6; // 8-bit
    localparam REG_EV_ST    = 4'h7; // 8-bit (read clears)

    // Timer modes
    localparam MODE_OFF       = 4'h0;
    localparam MODE_COUNT_UP  = 4'h1;
    localparam MODE_COUNT_DOWN= 4'h2;
    localparam MODE_NCO_CLK   = 4'h3;
    localparam MODE_NCO_VAR   = 4'h4;
    localparam MODE_PWM       = 4'h5;
    localparam MODE_CAPTURE   = 4'h6;
    localparam MODE_MEASURE   = 4'h7;
    // Proof modes used by the generated PCM5102A program. Timer 1 divides
    // Timer 0 BCK by 32 for a phase-coherent 48 kHz LRCK; Timer 2 serializes
    // signed test samples in I2S format on the same BCK/LRCK pair.
    localparam MODE_I2S_TX     = 4'h8;
    localparam MODE_I2S_LRCK   = 4'h9;

    // Event enable bits (8-bit)
    localparam EV_CMP_MATCH   = 8'h01;
    localparam EV_OVERFLOW    = 8'h02;
    localparam EV_PIN_RISE    = 8'h04;
    localparam EV_PIN_FALL    = 8'h08;
    localparam EV_PIN_BOTH    = 8'h0C;
    localparam EV_NCO_TOGGLE  = 8'h10;

    // Per-timer state
    reg [23:0] tuning_word [0:NUM_TIMERS-1];
    reg [23:0] phase_acc   [0:NUM_TIMERS-1];
    reg [15:0] counter     [0:NUM_TIMERS-1];
    reg [15:0] capture     [0:NUM_TIMERS-1];
    reg [15:0] compare     [0:NUM_TIMERS-1];
    reg [7:0]  mode        [0:NUM_TIMERS-1];
    reg [7:0]  ev_enable   [0:NUM_TIMERS-1];
    reg [7:0]  ev_status   [0:NUM_TIMERS-1];
    reg [15:0] prev_counter [0:NUM_TIMERS-1];
    reg        pin_prev    [0:NUM_TIMERS-1];
    reg [3:0]  i2s_lrck_div_count;
    reg        i2s_bck_prev;
    wire       i2s_data_out;

    i2s_tx u_i2s_tx (
        .clk(clk),
        .rst_n(rst_n),
        .bck(nco_clk_out[0]),
        .lrck(nco_clk_out[1]),
        .sample_phase_inc(tuning_word[2][15:0]),
        .data_out(i2s_data_out)
    );

    integer i;

    // Write handling
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < NUM_TIMERS; i = i + 1) begin
                tuning_word[i] <= 24'h0;
                phase_acc[i] <= 24'h0;
                counter[i] <= 16'h0;
                capture[i] <= 16'h0;
                compare[i] <= 16'h0;
                mode[i] <= 8'h0;
                ev_enable[i] <= 8'h0;
                ev_status[i] <= 8'h0;
                prev_counter[i] <= 16'h0;
                pin_prev[i] <= 1'b0;
            end
            nco_clk_out <= {NUM_TIMERS{1'b0}};
            timer_event <= {NUM_TIMERS{1'b0}};
            i2s_lrck_div_count <= 4'd0;
            i2s_bck_prev <= 1'b0;
        end else begin
            // Default: clear event outputs
            timer_event <= {NUM_TIMERS{1'b0}};

            // Handle writes - wr_addr[6:4] = timer index, wr_addr[3:0] = register offset
            if (wr_en) begin
                case (wr_addr[3:0])
                    REG_TUNING: begin
                        tuning_word[wr_addr[6:4]][7:0] <= wr_data[7:0];
                    end
                    REG_TUNING_H: begin
                        tuning_word[wr_addr[6:4]][23:8] <= wr_data[15:0];
                    end
                    REG_COUNTER: begin
                        counter[wr_addr[6:4]] <= wr_data;
                    end
                    REG_COMPARE: begin
                        compare[wr_addr[6:4]] <= wr_data;
                    end
                    REG_MODE: begin
                        mode[wr_addr[6:4]] <= wr_data[7:0];
                    end
                    REG_EV_EN: begin
                        ev_enable[wr_addr[6:4]] <= wr_data[7:0];
                    end
                endcase
            end

            // Timer logic per channel
            for (i = 0; i < NUM_TIMERS; i = i + 1) begin
                // NCO phase accumulator
                phase_acc[i] <= phase_acc[i] + tuning_word[i];

                // NCO output is the default. The two I2S modes below replace
                // this output with a BCK-derived LRCK or framed serial data.
                if (mode[i][3:0] != MODE_I2S_TX && mode[i][3:0] != MODE_I2S_LRCK)
                    nco_clk_out[i] <= phase_acc[i][23];

                if (i == 1 && mode[i][3:0] == MODE_I2S_LRCK) begin
                    if (!i2s_bck_prev && nco_clk_out[0]) begin
                        if (i2s_lrck_div_count == 4'd15) begin
                            i2s_lrck_div_count <= 4'd0;
                            nco_clk_out[i] <= ~nco_clk_out[i];
                        end else begin
                            i2s_lrck_div_count <= i2s_lrck_div_count + 1'b1;
                        end
                    end
                end

                if (i == 2 && mode[i][3:0] == MODE_I2S_TX)
                    nco_clk_out[i] <= i2s_data_out;

                // Mode-specific counter logic
                case (mode[i][3:0])
                    MODE_COUNT_UP: begin
                        counter[i] <= counter[i] + 1;
                        if (counter[i] == 16'hFFFF) begin
                            if ((ev_enable[i] & EV_OVERFLOW) != 8'h00) begin
                                ev_status[i] <= ev_status[i] | EV_OVERFLOW;
                                timer_event[i] <= 1'b1;
                            end
                        end
                    end
                    MODE_COUNT_DOWN: begin
                        if (counter[i] > 0) counter[i] <= counter[i] - 1;
                        if (counter[i] == 1) begin
                            if ((ev_enable[i] & EV_CMP_MATCH) != 8'h00) begin
                                ev_status[i] <= ev_status[i] | EV_CMP_MATCH;
                                timer_event[i] <= 1'b1;
                            end
                        end
                    end
                    MODE_NCO_CLK: begin
                        // Counter not used, NCO MSB is clock output
                    end
                    MODE_NCO_VAR: begin
                        // Variable duty: counter vs compare
                        counter[i] <= counter[i] + 1;
                        if (counter[i] >= compare[i]) begin
                            nco_clk_out[i] <= 1'b0;
                        end else begin
                            nco_clk_out[i] <= 1'b1;
                        end
                    end
                    MODE_PWM: begin
                        counter[i] <= counter[i] + 1;
                        nco_clk_out[i] <= (counter[i] < compare[i]);
                    end
                    MODE_CAPTURE: begin
                        counter[i] <= counter[i] + 1;
                        // Pin edge capture
                        if (pin_rise[i] && !pin_prev[i]) begin
                            capture[i] <= counter[i];
                            if ((ev_enable[i] & EV_PIN_RISE) != 8'h00) begin
                                ev_status[i] <= ev_status[i] | EV_PIN_RISE;
                                timer_event[i] <= 1'b1;
                            end
                        end
                        if (!pin_rise[i] && pin_prev[i]) begin
                            capture[i] <= counter[i];
                            if ((ev_enable[i] & EV_PIN_FALL) != 8'h00) begin
                                ev_status[i] <= ev_status[i] | EV_PIN_FALL;
                                timer_event[i] <= 1'b1;
                            end
                        end
                        pin_prev[i] <= pin_rise[i];
                    end
                    MODE_MEASURE: begin
                        counter[i] <= counter[i] + 1;
                        // Measure pulse width and period
                        if (pin_rise[i] && !pin_prev[i]) begin
                            capture[i] <= counter[i]; // Period
                            prev_counter[i] <= counter[i];
                            if ((ev_enable[i] & EV_PIN_RISE) != 8'h00) begin
                                ev_status[i] <= ev_status[i] | EV_PIN_RISE;
                                timer_event[i] <= 1'b1;
                            end
                        end
                        if (!pin_rise[i] && pin_prev[i]) begin
                            capture[i] <= counter[i] - prev_counter[i]; // Pulse width
                            if ((ev_enable[i] & EV_PIN_FALL) != 8'h00) begin
                                ev_status[i] <= ev_status[i] | EV_PIN_FALL;
                                timer_event[i] <= 1'b1;
                            end
                        end
                        pin_prev[i] <= pin_rise[i];
                    end
                endcase

                // Compare match event
                if (mode[i][3:0] != MODE_OFF && counter[i] == compare[i] && compare[i] != 0) begin
                    if ((ev_enable[i] & EV_CMP_MATCH) != 8'h00) begin
                        ev_status[i] <= ev_status[i] | EV_CMP_MATCH;
                        timer_event[i] <= 1'b1;
                    end
                end
            end

            i2s_bck_prev <= nco_clk_out[0];

            // Clear event status on read of REG_EV_ST (single sequential driver)
            if (!wr_en && wr_addr[3:0] == REG_EV_ST) begin
                ev_status[wr_addr[6:4]] <= 8'h00;
            end
        end
    end

    // Read handling
    always @(*) begin
        rd_data = 16'h0000;
        case (wr_addr[3:0])
            REG_TUNING:   rd_data = {8'h00, tuning_word[wr_addr[6:4]][7:0]};
            REG_TUNING_H: rd_data = tuning_word[wr_addr[6:4]][23:8];
            REG_COUNTER:  rd_data = counter[wr_addr[6:4]];
            REG_CAPTURE:  rd_data = capture[wr_addr[6:4]];
            REG_COMPARE:  rd_data = compare[wr_addr[6:4]];
            REG_MODE:     rd_data = {8'h00, mode[wr_addr[6:4]]};
            REG_EV_EN:    rd_data = {8'h00, ev_enable[wr_addr[6:4]]};
            REG_EV_ST:    rd_data = {8'h00, ev_status[wr_addr[6:4]]};
            default:      rd_data = 16'h0000;
        endcase
    end

endmodule

// Small, deterministic I2S source for the PCM5102A hardware proof. It sends
// 16-bit two's-complement samples on both channels, MSB first, with the I2S
// one-bit WS-to-MSB delay. The sample sign is a 440 Hz square test pattern;
// this is a non-musical bring-up signal, not an audio player.
module i2s_tx (
    input  wire clk,
    input  wire rst_n,
    input  wire bck,
    input  wire lrck,
    input  wire [15:0] sample_phase_inc,
    output reg  data_out
);
    reg bck_prev;
    reg lrck_prev;
    reg [4:0] bit_index;
    reg [15:0] sample_phase;
    reg [15:0] sample_word;
    wire [15:0] next_phase = sample_phase + sample_phase_inc;
    wire [15:0] next_sample = next_phase[15] ? 16'hC000 : 16'h4000;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bck_prev <= 1'b0;
            lrck_prev <= 1'b0;
            bit_index <= 5'd16;
            sample_phase <= 16'd0;
            sample_word <= 16'h4000;
            data_out <= 1'b0;
        end else begin
            bck_prev <= bck;

            // Update data on BCK's falling edge so it is stable before the
            // receiver samples it on the next rising edge.
            if (bck_prev && !bck) begin
                if (lrck != lrck_prev) begin
                    lrck_prev <= lrck;
                    // The first bit after a WS change belongs to the
                    // previous channel. Send the new MSB one BCK later.
                    bit_index <= 5'd0;
                    data_out <= 1'b0; // previous sample's LSB
                    if (!lrck) begin
                        sample_phase <= next_phase;
                        sample_word <= next_sample;
                    end
                end else if (bit_index < 5'd16) begin
                    data_out <= sample_word[15-bit_index];
                    bit_index <= bit_index + 1'b1;
                end else begin
                    data_out <= 1'b0;
                end
            end
        end
    end
endmodule
