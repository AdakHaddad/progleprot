`timescale 1ns/1ps
module tb_tt_hostspi;
    parameter real TCO = 2.0;
    parameter real HALF = 100.0;

    reg clk = 1'b0;
    always #10 clk = ~clk;

    reg rst_n = 1'b0;
    reg [7:0] ui_in = 8'h00;
    reg sck = 1'b0;
    reg mosi = 1'b0;
    reg cs_n = 1'b1;
    wire [7:0] uo_out;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;
    wire [7:0] uio_in = {5'b0, cs_n, mosi, sck};

    tt_um_protocol_emu dut (
        .ui_in(ui_in),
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
            @(negedge clk);
            #3 cs_n = 1'b0;
            mosi = frame_bits[63];
            for (bit_index = 63; bit_index >= 0; bit_index = bit_index - 1) begin
                #(HALF) sck = 1'b1;
                #(HALF) sck = 1'b0;
                if (bit_index > 0)
                    mosi <= #(TCO) frame_bits[bit_index - 1];
            end
            #(HALF) cs_n = 1'b1;
            #(4 * HALF);
        end
    endtask

    integer status_cycles = 0;
    integer cpu_cycles = 0;
    integer errors = 0;

    always @(posedge clk) begin
        if (uio_out[4])
            status_cycles = status_cycles + 1;
        if (dut.u_emu_ihp.u_cpu.cpu_running)
            cpu_cycles = cpu_cycles + 1;
    end

    initial begin
        #100 rst_n = 1'b1;
        #200;

        send_frame({16'h8264, 16'h815A}, 16'd0, 8'h01);
        send_frame({16'hFFFF, 16'hF202}, 16'd2, 8'h01);
        send_frame(32'd0, 16'd8, 8'h03);
        #20000;

        if (dut.u_emu_ihp.u_prog_ram.mem[0] !== 16'h815A) errors = errors + 1;
        if (dut.u_emu_ihp.u_prog_ram.mem[1] !== 16'h8264) errors = errors + 1;
        if (dut.u_emu_ihp.u_prog_ram.mem[2] !== 16'hF202) errors = errors + 1;
        if (dut.u_emu_ihp.u_prog_ram.mem[3] !== 16'hFFFF) errors = errors + 1;
        if (dut.u_emu_ihp.u_cpu.regs[1] !== 16'h005A) errors = errors + 1;
        if (cpu_cycles < 100) errors = errors + 1;
        if (status_cycles != cpu_cycles) errors = errors + 1;

        if (errors != 0)
            $fatal(1, "host SPI/WAIT/status regression: errors=%0d cpu_cycles=%0d status_cycles=%0d",
                   errors, cpu_cycles, status_cycles);

        $display("PASS TT host SPI mode 0 (TCO=%0.1f ns), program load, WAIT, STATUS_RUN (%0d cycles)",
                 TCO, status_cycles);
        $finish;
    end
endmodule
