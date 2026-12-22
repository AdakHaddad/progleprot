`timescale 1ns/1ps
module host_trace_player #(
    parameter PROG_DEPTH = 128,
    parameter ADDR_W = $clog2(PROG_DEPTH),
    parameter MIN_DURATION = 4
) (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              start,
    input  wire [15:0]       program_words,
    input  wire              host_write_during_playback,
    output reg  [ADDR_W-1:0] program_addr,
    input  wire [15:0]       program_data,
    output reg               active,
    output reg               done,
    output reg               error,
    output reg  [7:0]        pin_out,
    output reg  [7:0]        pin_oe
);
    localparam [2:0] S_IDLE = 3'd0;
    localparam [2:0] S_WAIT_LO = 3'd1;
    localparam [2:0] S_CAPTURE_LO = 3'd2;
    localparam [2:0] S_WAIT_HI = 3'd3;
    localparam [2:0] S_CAPTURE_HI = 3'd4;
    localparam [2:0] S_WAIT_EVENT = 3'd5;
    localparam [2:0] S_HOLD_LAST = 3'd6;

    reg [2:0] state;
    reg [ADDR_W-1:0] entry_index;
    reg [15:0] entries_remaining;
    reg [15:0] duration_word;
    reg [15:0] wait_left;
    reg [15:0] pending_output;
    reg [15:0] pending_duration;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_IDLE;
            entry_index <= {ADDR_W{1'b0}};
            entries_remaining <= 16'd0;
            duration_word <= 16'd0;
            wait_left <= 16'd0;
            pending_output <= 16'd0;
            pending_duration <= 16'd0;
            program_addr <= {ADDR_W{1'b0}};
            active <= 1'b0;
            done <= 1'b0;
            error <= 1'b0;
            pin_out <= 8'd0;
            pin_oe <= 8'd0;
        end else begin
            done <= 1'b0;
            if (active && wait_left != 0)
                wait_left <= wait_left - 1'b1;

            if (start) begin
                if (active) begin
                    state <= S_IDLE;
                    active <= 1'b0;
                    error <= 1'b1;
                    pin_oe <= 8'd0;
                end else if (program_words < 2 ||
                             program_words > PROG_DEPTH ||
                             program_words[0]) begin
                    state <= S_IDLE;
                    active <= 1'b0;
                    error <= 1'b1;
                    pin_oe <= 8'd0;
                end else begin
                    state <= S_WAIT_LO;
                    entry_index <= {ADDR_W{1'b0}};
                    entries_remaining <= program_words >> 1;
                    duration_word <= 16'd0;
                    wait_left <= 16'd0;
                    program_addr <= {ADDR_W{1'b0}};
                    active <= 1'b1;
                    error <= 1'b0;
                    pin_out <= 8'd0;
                    pin_oe <= 8'd0;
                end
            end else if (active && host_write_during_playback) begin
                state <= S_IDLE;
                active <= 1'b0;
                error <= 1'b1;
                pin_oe <= 8'd0;
            end else if (active && wait_left == 1'b1 &&
                         state != S_CAPTURE_HI &&
                         state != S_WAIT_EVENT &&
                         state != S_HOLD_LAST) begin
                state <= S_IDLE;
                active <= 1'b0;
                error <= 1'b1;
                pin_oe <= 8'd0;
            end else begin
                case (state)
                    S_IDLE: begin
                        active <= 1'b0;
                    end

                    S_WAIT_LO: begin
                        state <= S_CAPTURE_LO;
                    end

                    S_CAPTURE_LO: begin
                        duration_word <= program_data;
                        program_addr <= (entry_index << 1) + 1'b1;
                        state <= S_WAIT_HI;
                    end

                    S_WAIT_HI: begin
                        state <= S_CAPTURE_HI;
                    end

                    S_CAPTURE_HI: begin
                        if (duration_word < MIN_DURATION) begin
                            state <= S_IDLE;
                            active <= 1'b0;
                            error <= 1'b1;
                            pin_oe <= 8'd0;
                        end else if (entry_index == 0) begin
                            pin_out <= program_data[15:8];
                            pin_oe <= program_data[7:0];
                            wait_left <= duration_word;
                            if (entries_remaining == 1) begin
                                entries_remaining <= 16'd0;
                                state <= S_HOLD_LAST;
                            end else begin
                                entries_remaining <= entries_remaining - 1'b1;
                                entry_index <= {{(ADDR_W-1){1'b0}}, 1'b1};
                                program_addr <= {{(ADDR_W-2){1'b0}}, 2'b10};
                                state <= S_WAIT_LO;
                            end
                        end else if (wait_left == 1'b1) begin
                            pin_out <= program_data[15:8];
                            pin_oe <= program_data[7:0];
                            wait_left <= duration_word;
                            if (entries_remaining == 1) begin
                                entries_remaining <= 16'd0;
                                state <= S_HOLD_LAST;
                            end else begin
                                entries_remaining <= entries_remaining - 1'b1;
                                entry_index <= entry_index + 1'b1;
                                program_addr <= (entry_index + 1'b1) << 1;
                                state <= S_WAIT_LO;
                            end
                        end else if (wait_left > 1) begin
                            pending_output <= program_data;
                            pending_duration <= duration_word;
                            state <= S_WAIT_EVENT;
                        end else begin
                            state <= S_IDLE;
                            active <= 1'b0;
                            error <= 1'b1;
                            pin_oe <= 8'd0;
                        end
                    end

                    S_WAIT_EVENT: begin
                        if (wait_left == 1'b1) begin
                            pin_out <= pending_output[15:8];
                            pin_oe <= pending_output[7:0];
                            wait_left <= pending_duration;
                            if (entries_remaining == 1) begin
                                entries_remaining <= 16'd0;
                                state <= S_HOLD_LAST;
                            end else begin
                                entries_remaining <= entries_remaining - 1'b1;
                                entry_index <= entry_index + 1'b1;
                                program_addr <= (entry_index + 1'b1) << 1;
                                state <= S_WAIT_LO;
                            end
                        end
                    end

                    S_HOLD_LAST: begin
                        if (wait_left == 1'b1) begin
                            state <= S_IDLE;
                            active <= 1'b0;
                            done <= 1'b1;
                            pin_oe <= 8'd0;
                        end
                    end

                    default: begin
                        state <= S_IDLE;
                        active <= 1'b0;
                        error <= 1'b1;
                        pin_oe <= 8'd0;
                    end
                endcase
            end
        end
    end
endmodule
