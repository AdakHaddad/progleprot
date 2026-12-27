`timescale 1ns/1ps
module tb_i2s_capture;
    reg clk=0, rst_n=0, wr=0, start=0, arm=0;
    always #10 clk=~clk;
    reg [15:0] addr=0, data=0;
    reg [15:0] image[0:127];
    reg [1023:0] program_path, capture_path;
    reg [5:0] rd_idx=0;
    wire [15:0] rd_data, dbg;
    wire [7:0] pins, oe;
    wire miso, running, error;
    integer i, f;
    reg [15:0] span_lo, span_hi;
    emu_top #(.USE_EXTERNAL_HOST(1), .ENABLE_DISCOVERY(0), .PROG_DEPTH(128)) dut (
        .clk(clk), .rst_n(rst_n), .pin_in(8'b0), .pin_out(pins), .pin_oe(oe),
        .spi_sck(1'b0), .spi_mosi(1'b0), .spi_miso(miso), .spi_cs_n(1'b1),
        .ext_host_wr_en(wr), .ext_host_wr_addr(addr), .ext_host_wr_data(data),
        .ext_host_start(start), .ext_host_prog_len(16'b0),
        .cpu_running(running), .cpu_error(error), .dbg_reg_idx(4'b0), .dbg_reg_data(dbg)
    );
    i2s_capture cap (.clk(clk), .rst_n(rst_n), .pins(pins), .arm(arm),
                     .roles({3'd0,3'd1,3'd2}), .rd_idx(rd_idx), .rd_data(rd_data));
    initial begin
        if (!$value$plusargs("program=%s", program_path) ||
            !$value$plusargs("capture=%s", capture_path)) $fatal(1, "missing paths");
        $readmemh(program_path, image, 0, 49);
        repeat (4) @(negedge clk);
        rst_n=1;
        for (i=0; i<50; i=i+1) begin
            wr=1; addr=i; data=image[i]; @(negedge clk);
        end
        wr=0; start=1; @(negedge clk); start=0;
        wait (oe[2:0] == 3'b111);
        repeat (1000) @(negedge clk);
        arm=1; @(negedge clk); arm=0; rd_idx=32;
        wait (rd_data[15]);
        @(negedge clk);
        f=$fopen(capture_path,"w");
        if (!f) $fatal(1,"cannot open capture");
        $fwrite(f,"{\"roles\":[0,1,2],\"words\":[");
        for (i=0;i<32;i=i+1) begin
            rd_idx=i; #1;
            if (i != 0) $fwrite(f,",");
            $fwrite(f,"%0d",rd_data);
        end
        rd_idx=33; #1; span_lo=rd_data;
        rd_idx=34; #1; span_hi=rd_data;
        $fwrite(f,"],\"span_cycles\":%0d}\n",{span_hi,span_lo});
        $fclose(f);
        $display("PASS captured 256 BCK samples, span=%0d",{span_hi,span_lo});
        $finish;
    end
    initial begin #10000000; $fatal(1,"capture timeout"); end
endmodule
