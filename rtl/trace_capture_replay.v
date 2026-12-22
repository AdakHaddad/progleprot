`timescale 1ns/1ps
module trace_capture_replay #(
    parameter NUM_PINS = 8,
    parameter DEPTH = 256,
    parameter TIME_W = 24,
    parameter COUNT_W = (DEPTH <= 1) ? 1 : $clog2(DEPTH + 1)
) (
    input  wire                   clk,
    input  wire                   rst_n,
    input  wire                   capture_start,
    input  wire                   capture_stop,
    input  wire [NUM_PINS-1:0]    pin_in,
    output reg                    capture_active,
    output reg                    capture_done,
    output reg                    capture_overflow,
    output reg                    capture_error,
    output reg  [COUNT_W-1:0]     trace_count,
    output reg  [TIME_W-1:0]      trace_length,
    input  wire                   replay_start,
    input  wire [NUM_PINS-1:0]    replay_mask,
    output reg                    replay_active,
    output reg                    replay_done,
    output reg                    replay_error,
    output reg  [NUM_PINS-1:0]    pin_out,
    output reg  [NUM_PINS-1:0]    pin_oe
);
    localparam [TIME_W-1:0] TIME_MAX = {TIME_W{1'b1}};

    reg [TIME_W-1:0] trace_times [0:DEPTH-1];
    reg [NUM_PINS-1:0] trace_pins [0:DEPTH-1];
    reg [NUM_PINS-1:0] last_pins;
    reg [TIME_W-1:0] capture_elapsed;
    reg [TIME_W-1:0] replay_elapsed;
    reg [COUNT_W-1:0] replay_index;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            capture_active <= 1'b0;
            capture_done <= 1'b0;
            capture_overflow <= 1'b0;
            capture_error <= 1'b0;
            trace_count <= {COUNT_W{1'b0}};
            trace_length <= {TIME_W{1'b0}};
            last_pins <= {NUM_PINS{1'b0}};
            capture_elapsed <= {TIME_W{1'b0}};
            replay_active <= 1'b0;
            replay_done <= 1'b0;
            replay_error <= 1'b0;
            replay_elapsed <= {TIME_W{1'b0}};
            replay_index <= {COUNT_W{1'b0}};
            pin_out <= {NUM_PINS{1'b0}};
            pin_oe <= {NUM_PINS{1'b0}};
        end else begin
            capture_done <= 1'b0;
            replay_done <= 1'b0;

            if (capture_start) begin
                if (capture_active || replay_active) begin
                    capture_error <= 1'b1;
                end else begin
                    capture_active <= 1'b1;
                    capture_overflow <= 1'b0;
                    capture_error <= 1'b0;
                    trace_count <= {{(COUNT_W-1){1'b0}}, 1'b1};
                    trace_length <= {TIME_W{1'b0}};
                    last_pins <= pin_in;
                    capture_elapsed <= {TIME_W{1'b0}};
                    trace_times[0] <= {TIME_W{1'b0}};
                    trace_pins[0] <= pin_in;
                end
            end

            if (capture_active) begin
                if (capture_elapsed == TIME_MAX) begin
                    capture_active <= 1'b0;
                    capture_done <= 1'b1;
                    capture_overflow <= 1'b1;
                    trace_length <= TIME_MAX;
                end else begin
                    if (pin_in != last_pins) begin
                        last_pins <= pin_in;
                        if (trace_count < DEPTH) begin
                            trace_times[trace_count] <= capture_elapsed + 1'b1;
                            trace_pins[trace_count] <= pin_in;
                            trace_count <= trace_count + 1'b1;
                        end else begin
                            capture_active <= 1'b0;
                            capture_done <= 1'b1;
                            capture_overflow <= 1'b1;
                            trace_length <= capture_elapsed + 1'b1;
                        end
                    end

                    if (capture_stop) begin
                        capture_active <= 1'b0;
                        capture_done <= 1'b1;
                        trace_length <= capture_elapsed + 1'b1;
                    end else begin
                        capture_elapsed <= capture_elapsed + 1'b1;
                    end
                end
            end else if (capture_stop) begin
                capture_error <= 1'b1;
            end

            if (replay_start) begin
                if (capture_active || capture_start || replay_active ||
                    capture_overflow || capture_error || trace_count == 0 ||
                    trace_length == 0 || replay_mask == 0) begin
                    replay_error <= 1'b1;
                end else begin
                    replay_active <= 1'b1;
                    replay_error <= 1'b0;
                    replay_elapsed <= {TIME_W{1'b0}};
                    replay_index <= {{(COUNT_W-1){1'b0}}, 1'b1};
                    pin_out <= trace_pins[0];
                    pin_oe <= replay_mask;
                end
            end

            if (replay_active) begin
                if (replay_elapsed >= trace_length - 1'b1) begin
                    replay_active <= 1'b0;
                    replay_done <= 1'b1;
                    pin_oe <= {NUM_PINS{1'b0}};
                end else begin
                    if (replay_index < trace_count) begin
                        if (trace_times[replay_index] == replay_elapsed + 1'b1) begin
                            pin_out <= trace_pins[replay_index];
                            replay_index <= replay_index + 1'b1;
                        end else if (trace_times[replay_index] < replay_elapsed + 1'b1) begin
                            replay_active <= 1'b0;
                            replay_error <= 1'b1;
                            pin_oe <= {NUM_PINS{1'b0}};
                        end
                    end
                    replay_elapsed <= replay_elapsed + 1'b1;
                end
            end
        end
    end
endmodule
