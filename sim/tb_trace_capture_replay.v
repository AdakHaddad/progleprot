`timescale 1ns/1ps
module tb_trace_capture_replay;
    localparam DEPTH = 64;
    localparam COUNT_W = $clog2(DEPTH + 1);

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg capture_start = 1'b0;
    reg capture_stop = 1'b0;
    reg [7:0] pin_in = 8'h00;
    reg replay_start = 1'b0;
    reg [7:0] replay_mask = 8'h00;
    wire capture_active;
    wire capture_done;
    wire capture_overflow;
    wire capture_error;
    wire [COUNT_W-1:0] trace_count;
    wire [23:0] trace_length;
    wire replay_active;
    wire replay_done;
    wire replay_error;
    wire [7:0] pin_out;
    wire [7:0] pin_oe;

    integer cycle_no = 0;
    integer capture_cycle_start;
    integer expected_count;
    integer expected_length;
    integer i;
    reg [23:0] expected_time [0:127];
    reg [7:0] expected_pins [0:127];
    reg [7:0] wanted_pins;

    always #10 clk = ~clk;
    always @(posedge clk)
        cycle_no <= cycle_no + 1;

    trace_capture_replay #(.DEPTH(DEPTH)) dut (
        .clk(clk),
        .rst_n(rst_n),
        .capture_start(capture_start),
        .capture_stop(capture_stop),
        .pin_in(pin_in),
        .capture_active(capture_active),
        .capture_done(capture_done),
        .capture_overflow(capture_overflow),
        .capture_error(capture_error),
        .trace_count(trace_count),
        .trace_length(trace_length),
        .replay_start(replay_start),
        .replay_mask(replay_mask),
        .replay_active(replay_active),
        .replay_done(replay_done),
        .replay_error(replay_error),
        .pin_out(pin_out),
        .pin_oe(pin_oe)
    );

    task begin_capture(input [7:0] initial_pins);
        begin
            @(negedge clk);
            pin_in = initial_pins;
            capture_start = 1'b1;
            expected_count = 1;
            expected_time[0] = 24'd0;
            expected_pins[0] = initial_pins;
            @(negedge clk);
            capture_start = 1'b0;
            capture_cycle_start = cycle_no;
        end
    endtask

    task change_after(input integer cycles, input [7:0] next_pins);
        begin
            repeat (cycles) @(negedge clk);
            if (next_pins != pin_in) begin
                expected_time[expected_count] = cycle_no - capture_cycle_start + 1;
                expected_pins[expected_count] = next_pins;
                expected_count = expected_count + 1;
                pin_in = next_pins;
            end
        end
    endtask

    task finish_capture(input integer idle_cycles);
        begin
            repeat (idle_cycles) @(negedge clk);
            capture_stop = 1'b1;
            expected_length = cycle_no - capture_cycle_start + 1;
            @(negedge clk);
            capture_stop = 1'b0;
            if (!capture_done || capture_active)
                $fatal(1, "capture did not complete");
            if (capture_error || capture_overflow)
                $fatal(1, "capture reported error or overflow");
            if (trace_count != expected_count)
                $fatal(1, "captured %0d events; expected %0d", trace_count, expected_count);
            if (trace_length != expected_length)
                $fatal(1, "trace length %0d; expected %0d", trace_length, expected_length);
        end
    endtask

    task check_replay(input [7:0] mask);
        integer t;
        integer event_idx;
        begin
            @(negedge clk);
            replay_mask = mask;
            replay_start = 1'b1;
            @(negedge clk);
            replay_start = 1'b0;
            if (replay_error || !replay_active)
                $fatal(1, "valid trace was rejected for replay");

            event_idx = 0;
            for (t = 0; t < expected_length; t = t + 1) begin
                while (event_idx + 1 < expected_count &&
                       expected_time[event_idx + 1] <= t)
                    event_idx = event_idx + 1;
                wanted_pins = expected_pins[event_idx];
                if ((pin_out & mask) !== (wanted_pins & mask) || pin_oe !== mask)
                    $fatal(1, "replay mismatch at cycle %0d: pins=%02x oe=%02x expected=%02x mask=%02x",
                           t, pin_out, pin_oe, wanted_pins, mask);
                if (t + 1 < expected_length)
                    @(negedge clk);
            end

            @(negedge clk);
            if (!replay_done || replay_active || pin_oe != 8'h00)
                $fatal(1, "replay did not finish and release outputs");
        end
    endtask

    task test_uart_trace;
        reg [7:0] pins;
        reg [7:0] data;
        integer bit_idx;
        begin
            pins = 8'hFF;
            data = 8'hA5;
            begin_capture(pins);
            change_after(2, 8'hFE);
            pins = 8'hFE;
            for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
                pins[0] = data[bit_idx];
                change_after(4, pins);
            end
            change_after(4, 8'hFF);
            finish_capture(5);
            check_replay(8'h01);
            $display("PASS generic capture/replay: UART-like trace");
        end
    endtask

    task test_spi_trace;
        reg [7:0] pins;
        reg [7:0] data;
        integer bit_idx;
        begin
            pins = 8'h04;
            data = 8'hA5;
            begin_capture(pins);
            change_after(2, 8'h00);
            pins = 8'h00;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                pins[1] = data[bit_idx];
                change_after(2, pins);
                pins[0] = 1'b1;
                change_after(2, pins);
                pins[0] = 1'b0;
                change_after(2, pins);
            end
            change_after(2, 8'h04);
            finish_capture(4);
            check_replay(8'h07);
            $display("PASS generic capture/replay: SPI-like trace");
        end
    endtask

    task test_i2c_trace;
        reg [7:0] pins;
        reg [7:0] data;
        integer bit_idx;
        begin
            pins = 8'h18;
            data = 8'hA0;
            begin_capture(pins);
            change_after(2, 8'h10);
            pins = 8'h10;
            change_after(2, 8'h00);
            pins = 8'h00;
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                pins[3] = data[bit_idx];
                change_after(2, pins);
                pins[4] = 1'b1;
                change_after(2, pins);
                pins[4] = 1'b0;
                change_after(2, pins);
            end
            pins[3] = 1'b0;
            change_after(2, pins);
            pins[4] = 1'b1;
            change_after(2, pins);
            pins[3] = 1'b1;
            change_after(2, pins);
            finish_capture(4);
            check_replay(8'h18);
            $display("PASS generic capture/replay: I2C-like trace");
        end
    endtask

    task test_unknown_trace;
        reg [7:0] pattern;
        integer bit_idx;
        begin
            pattern = 8'h00;
            begin_capture(pattern);
            for (bit_idx = 0; bit_idx < 24; bit_idx = bit_idx + 1) begin
                pattern = {pattern[6:0], pattern[7] ^ pattern[5] ^ 1'b1};
                change_after((bit_idx % 3) + 1, pattern);
            end
            finish_capture(3);
            check_replay(8'hFF);
            $display("PASS generic capture/replay: unnamed multi-pin trace");
        end
    endtask

    task test_invalid_operations;
        begin
            @(negedge clk);
            capture_stop = 1'b1;
            @(negedge clk);
            capture_stop = 1'b0;
            if (!capture_error || capture_active)
                $fatal(1, "capture stop while idle was not reported");

            begin_capture(8'h00);
            finish_capture(2);
            @(negedge clk);
            replay_mask = 8'h00;
            replay_start = 1'b1;
            @(negedge clk);
            replay_start = 1'b0;
            if (!replay_error || replay_active || pin_oe != 8'h00)
                $fatal(1, "zero-mask replay was not rejected");
            check_replay(8'h01);
            $display("PASS generic capture/replay: invalid operations reported");
        end
    endtask

    task test_overflow;
        integer edge_idx;
        begin
            begin_capture(8'h00);
            for (edge_idx = 0; edge_idx < DEPTH; edge_idx = edge_idx + 1)
                change_after(1, pin_in ^ 8'h01);
            @(negedge clk);
            if (!capture_overflow || capture_active || trace_count != DEPTH)
                $fatal(1, "capture capacity exhaustion was not reported");
            @(negedge clk);
            replay_start = 1'b1;
            @(negedge clk);
            replay_start = 1'b0;
            if (!replay_error || replay_active || pin_oe != 8'h00)
                $fatal(1, "overflowed partial trace was not rejected");
            $display("PASS generic capture/replay: overflow reported and replay rejected");
        end
    endtask

    initial begin
        repeat (3) @(negedge clk);
        rst_n = 1'b1;
        test_invalid_operations();
        test_uart_trace();
        test_spi_trace();
        test_i2c_trace();
        test_unknown_trace();
        test_overflow();
        $display("PASS protocol-neutral timestamped pin-trace capture and replay");
        $finish;
    end
endmodule
