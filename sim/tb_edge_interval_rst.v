`timescale 1ns/1ps
module tb_edge_interval_rst;
    reg clk = 0;
    reg rst_n = 0;
    reg sig = 0;
    wire ev, idle, level;
    wire [15:0] interval;

    edge_interval #(.CNT_W(16)) dut (
        .clk(clk), .rst_n(rst_n), .signal_in(sig),
        .event_valid(ev), .interval_cycles(interval),
        .idle(idle), .level(level)
    );

    always #5 clk = ~clk;

    integer errors = 0;
    initial begin
        rst_n = 1; #1; rst_n = 0;
        #1;
        if (ev !== 1'b0 || idle !== 1'b0 || level !== 1'b0 || interval !== 16'd0) begin
            $display("FAIL reset outputs: ev=%b idle=%b level=%b int=%0d", ev, idle, level, interval);
            errors = errors + 1;
        end
        if (dut.sync_q !== 1'b0 || dut.sync_qq !== 1'b0 || dut.prev !== 1'b0 || dut.seen_edge !== 1'b0) begin
            $display("FAIL reset internal regs");
            errors = errors + 1;
        end
        @(posedge clk);
        rst_n = 1;
        // One edge: must NOT emit event_valid on the very first edge after reset
        sig = 1; repeat (5) @(posedge clk);
        if (ev !== 1'b0) begin
            $display("FAIL first edge emitted event_valid");
            errors = errors + 1;
        end
        // Second edge 10 cycles after first
        repeat (5) @(posedge clk);
        sig = 0;
        repeat (5) @(posedge clk);
        if (errors == 0)
            $display("ALL TESTS PASSED");
        else
            $display("FAILED with %0d errors", errors);
        $finish;
    end
endmodule
