module host_if_props #(
    parameter ADDR_W = 8,
    parameter DATA_W = 16
) (
    input wire clk,
    input wire rst_n,
    input wire spi_sck,
    input wire spi_mosi,
    input wire spi_cs_n
);
    wire              spi_miso;
    wire              ram_wr_en;
    wire [ADDR_W-1:0] ram_wr_addr;
    wire [DATA_W-1:0] ram_wr_data;
    wire              seq_start;
    wire [ADDR_W-1:0] seq_prog_len;
    wire [1:0]        host_state;

    host_if #(.ADDR_W(ADDR_W), .DATA_W(DATA_W)) dut (
        .clk(clk),
        .rst_n(rst_n),
        .spi_sck(spi_sck),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),
        .spi_cs_n(spi_cs_n),
        .ram_wr_en(ram_wr_en),
        .ram_wr_addr(ram_wr_addr),
        .ram_wr_data(ram_wr_data),
        .seq_start(seq_start),
        .seq_prog_len(seq_prog_len),
        .host_state(host_state)
    );

    reg f_past_valid = 1'b0;
    always @(posedge clk) f_past_valid <= 1'b1;

    always @(posedge clk) begin
        if (f_past_valid && !$past(rst_n)) begin
            // Reset invariants: idle, no writes, no start pulse, MISO low
            assert(ram_wr_en == 1'b0);
            assert(seq_start == 1'b0);
            assert(host_state == 2'd0);
            assert(spi_miso == 1'b0);
        end else if (f_past_valid && $past(rst_n) && rst_n) begin
            // seq_start must only pulse for 1 cycle
            if ($past(seq_start))
                assert(!seq_start);
            // MISO is tied low in this revision
            assert(spi_miso == 1'b0);
        end
    end
endmodule
