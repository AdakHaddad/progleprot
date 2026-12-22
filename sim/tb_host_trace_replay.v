`timescale 1ns/1ps
module tb_host_trace_replay;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg spi_sck = 1'b0;
    reg spi_mosi = 1'b0;
    reg spi_cs_n = 1'b1;
    wire spi_miso;
    wire [7:0] pin_out;
    wire [7:0] pin_oe;
    wire replay_active;
    wire replay_done;
    wire replay_error;

    integer cycle_count = 0;
    integer observed_events = 0;
    integer last_event_cycle = -1;
    integer i;
    reg monitor_events = 1'b0;
    reg [63:0] host_frames [0:3];
    reg [8*256-1:0] frame_file;
    reg [7:0] last_pins = 8'h00;
    reg [7:0] last_oe = 8'h00;

    always #10 clk = ~clk;
    always @(posedge clk)
        cycle_count <= cycle_count + 1;

    host_trace_replay dut (
        .clk(clk),
        .rst_n(rst_n),
        .spi_sck(spi_sck),
        .spi_mosi(spi_mosi),
        .spi_cs_n(spi_cs_n),
        .spi_miso(spi_miso),
        .pin_out(pin_out),
        .pin_oe(pin_oe),
        .replay_active(replay_active),
        .replay_done(replay_done),
        .replay_error(replay_error)
    );

    function [63:0] make_cmd(input [31:0] data, input [15:0] addr, input [7:0] cmd);
        make_cmd = {data, addr, cmd, 8'h00};
    endfunction

    task send_command(input [63:0] command);
        integer bit_idx;
        begin
            @(negedge clk);
            spi_cs_n = 1'b0;
            repeat (5) @(negedge clk);
            for (bit_idx = 63; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                spi_mosi = command[bit_idx];
                repeat (3) @(negedge clk);
                spi_sck = 1'b1;
                repeat (3) @(negedge clk);
                spi_sck = 1'b0;
            end
            repeat (6) @(negedge clk);
            spi_cs_n = 1'b1;
            repeat (8) @(negedge clk);
        end
    endtask

    task write_record(input [15:0] index, input [31:0] payload);
        begin
            send_command(make_cmd(payload, index * 2, 8'h01));
        end
    endtask

    task run_program(input [15:0] word_count);
        begin
            send_command(make_cmd(32'd0, word_count, 8'h03));
        end
    endtask

    always @(negedge clk) begin
        if (monitor_events && replay_active &&
            (pin_out !== last_pins || pin_oe !== last_oe)) begin
            case (observed_events)
                0: begin
                    if (pin_out !== 8'hA5 || pin_oe !== 8'hFF)
                        $fatal(1, "first trace state mismatch: pins=%02x oe=%02x", pin_out, pin_oe);
                end
                1: begin
                    if (pin_out !== 8'h3C || pin_oe !== 8'h0F ||
                        cycle_count - last_event_cycle != 100)
                        $fatal(1, "second trace state/timing mismatch at cycle %0d", cycle_count);
                end
                2: begin
                    if (pin_out !== 8'h55 || pin_oe !== 8'h0F ||
                        cycle_count - last_event_cycle != 100)
                        $fatal(1, "third trace state/timing mismatch at cycle %0d", cycle_count);
                end
                default: $fatal(1, "unexpected replay state");
            endcase
            observed_events = observed_events + 1;
            last_event_cycle = cycle_count;
        end
        last_pins = pin_out;
        last_oe = pin_oe;
    end

    initial begin
        if (!$value$plusargs("frames=%s", frame_file))
            $fatal(1, "pass +frames=<compiled host frame file>");
        $readmemh(frame_file, host_frames);
        repeat (4) @(negedge clk);
        rst_n = 1'b1;
        repeat (4) @(negedge clk);

        observed_events = 0;
        last_event_cycle = -1;
        monitor_events = 1'b1;
        for (i = 0; i < 4; i = i + 1)
            send_command(host_frames[i]);

        i = 0;
        while (!replay_done && i < 1000) begin
            @(negedge clk);
            i = i + 1;
        end
        if (!replay_done || replay_active || replay_error || pin_oe != 8'h00)
            $fatal(1, "valid host trace failed: active=%b error=%b oe=%02x",
                   replay_active, replay_error, pin_oe);
        if (observed_events != 3)
            $fatal(1, "observed %0d output states; expected 3", observed_events);
        monitor_events = 1'b0;
        $display("PASS host-assisted trace playback: 3 states, 100 cycles/state, 8-pin masks");

        write_record(0, 32'hA5010003);
        run_program(16'd2);
        i = 0;
        while (!replay_error && i < 100) begin
            @(negedge clk);
            i = i + 1;
        end
        if (!replay_error || replay_active || pin_oe != 8'h00)
            $fatal(1, "short-duration trace was not rejected");
        $display("PASS host-assisted trace playback: unsupported timing rejected");

        run_program(16'd3);
        @(negedge clk);
        if (!replay_error || replay_active || pin_oe != 8'h00)
            $fatal(1, "odd program length was not rejected");
        $display("PASS host-assisted trace playback: malformed program rejected");
        $finish;
    end
endmodule
