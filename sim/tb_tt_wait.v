`timescale 1ns/1ps
module tb_tt_wait;
    reg clk = 1'b0;
    always #10 clk = ~clk;

    reg rst_n = 1'b0;
    reg sck = 1'b0;
    reg mosi = 1'b0;
    reg cs_n = 1'b1;
    wire [7:0] uo_out;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;
    wire [7:0] uio_in = {5'b0, cs_n, mosi, sck};

    tt_um_protocol_emu dut (
        .ui_in(8'h00),
        .uo_out(uo_out),
        .uio_in(uio_in),
        .uio_out(uio_out),
        .uio_oe(uio_oe),
        .ena(1'b1),
        .clk(clk),
        .rst_n(rst_n)
    );

    task send_frame(input [31:0] data, input [15:0] addr, input [7:0] cmd);
        reg [63:0] frame_bits;
        integer bit_index;
        begin
            frame_bits = {data, addr, cmd, 8'h00};
            cs_n = 1'b0;
            repeat (3) @(posedge clk);
            for (bit_index = 63; bit_index >= 0; bit_index = bit_index - 1) begin
                mosi = frame_bits[bit_index];
                repeat (3) @(posedge clk);
                sck = 1'b1;
                repeat (3) @(posedge clk);
                sck = 1'b0;
            end
            cs_n = 1'b1;
            repeat (5) @(posedge clk);
        end
    endtask

    integer cycles = 0;
    integer status_cycles = 0;
    integer pin0_rise_cycle = -1;
    integer pin0_fall_cycle = -1;
    reg pin0_d = 1'b0;
    reg [15:0] prog_words [0:7];

    always @(posedge clk) begin
        cycles = cycles + 1;
        if (uio_out[4])
            status_cycles = status_cycles + 1;
        if (uo_out[0] && !pin0_d)
            pin0_rise_cycle = cycles;
        if (!uo_out[0] && pin0_d)
            pin0_fall_cycle = cycles;
        pin0_d <= uo_out[0];
    end

    integer i;
    integer pin0_high_cycles;

    initial begin
        prog_words[0] = 16'h8100; // x1 = pin 0
        prog_words[1] = 16'hF110; // Enable output on pin 0
        prog_words[2] = 16'h8264; // x2 = 100 cycles
        prog_words[3] = 16'hF010; // Drive pin 0 high
        prog_words[4] = 16'hF202; // WAIT for x2 cycles
        prog_words[5] = 16'h8301; // x3 = pin 1
        prog_words[6] = 16'hF030; // Drive pin 1, replacing pin 0 output
        prog_words[7] = 16'hFFFF; // HALT

        #100 rst_n = 1'b1;
        #200;
        for (i = 0; i < 8; i = i + 2)
            send_frame({prog_words[i + 1], prog_words[i]}, i, 8'h01);
        send_frame(32'd0, 16'd16, 8'h03);
        #20000;

        if (pin0_rise_cycle < 0 || pin0_fall_cycle < 0)
            $fatal(1, "WAIT test did not observe both pin 0 transitions");
        pin0_high_cycles = pin0_fall_cycle - pin0_rise_cycle;
        if (pin0_high_cycles < 100 || pin0_high_cycles > 120)
            $fatal(1, "WAIT requested 100 cycles but pin 0 stayed high for %0d cycles",
                   pin0_high_cycles);
        if (status_cycles == 0)
            $fatal(1, "STATUS_RUN was never high during WAIT program");

        $display("PASS TT WAIT: pin 0 high %0d cycles for WAIT 100; STATUS_RUN high %0d cycles",
                 pin0_high_cycles, status_cycles);
        $finish;
    end
endmodule
