module uart_auto_echo #(
    parameter integer BIT_PERIOD = 100
) (
    input  wire clk,
    input  wire rst_n,
    input  wire enable,
    input  wire serial_in,
    output reg  serial_out,
    output reg  overflow,
    output reg  frame_error
);
    localparam [15:0] BIT_PERIOD_CYCLES = BIT_PERIOD;

    wire        rx_word_valid;
    wire [15:0] rx_word_data;
    wire        rx_frame_err;
    wire [7:0]  rx_frames_ok;
    wire [7:0]  rx_frames_err;

    async_framer u_rx (
        .msb_first(1'b0),
        .parity_en(1'b0),
        .word_bits_m1(4'd7),
        .parity_odd(1'b0),
        .bit_period(BIT_PERIOD_CYCLES),
        .stop_bits_2(1'b0),
        .rst_n(rst_n),
        .clk(clk),
        .signal_in(serial_in),
        .clear(~enable),
        .word_valid(rx_word_valid),
        .word_data(rx_word_data),
        .frame_err(rx_frame_err),
        .frames_ok(rx_frames_ok),
        .frames_err(rx_frames_err)
    );

    reg [7:0] shift_data;
    reg [7:0] pending_data;
    reg [3:0] bit_index;
    reg [15:0] cycles_left;
    reg pending_valid;
    reg tx_busy;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            serial_out <= 1'b1;
            overflow <= 1'b0;
            frame_error <= 1'b0;
            shift_data <= 8'd0;
            pending_data <= 8'd0;
            bit_index <= 4'd0;
            cycles_left <= 16'd0;
            pending_valid <= 1'b0;
            tx_busy <= 1'b0;
        end else if (!enable) begin
            serial_out <= 1'b1;
            overflow <= 1'b0;
            frame_error <= 1'b0;
            bit_index <= 4'd0;
            cycles_left <= 16'd0;
            pending_valid <= 1'b0;
            tx_busy <= 1'b0;
        end else begin
            if (rx_frame_err)
                frame_error <= 1'b1;

            if (!tx_busy) begin
                if (pending_valid) begin
                    shift_data <= pending_data;
                    serial_out <= 1'b0;
                    bit_index <= 4'd0;
                    cycles_left <= BIT_PERIOD_CYCLES - 16'd1;
                    pending_valid <= 1'b0;
                    tx_busy <= 1'b1;
                    if (rx_word_valid) begin
                        pending_data <= rx_word_data[7:0];
                        pending_valid <= 1'b1;
                    end
                end else if (rx_word_valid) begin
                    shift_data <= rx_word_data[7:0];
                    serial_out <= 1'b0;
                    bit_index <= 4'd0;
                    cycles_left <= BIT_PERIOD_CYCLES - 16'd1;
                    tx_busy <= 1'b1;
                end
            end else if (rx_word_valid) begin
                if (!pending_valid) begin
                    pending_data <= rx_word_data[7:0];
                    pending_valid <= 1'b1;
                end else begin
                    overflow <= 1'b1;
                end
            end

            if (tx_busy) begin
                if (cycles_left != 16'd0) begin
                    cycles_left <= cycles_left - 16'd1;
                end else begin
                    cycles_left <= BIT_PERIOD_CYCLES - 16'd1;
                    if (bit_index < 4'd8) begin
                        serial_out <= shift_data[0];
                        shift_data <= {1'b0, shift_data[7:1]};
                        bit_index <= bit_index + 4'd1;
                    end else if (bit_index == 4'd8) begin
                        serial_out <= 1'b1;
                        bit_index <= 4'd9;
                    end else begin
                        serial_out <= 1'b1;
                        bit_index <= 4'd0;
                        tx_busy <= 1'b0;
                    end
                end
            end
        end
    end
endmodule
