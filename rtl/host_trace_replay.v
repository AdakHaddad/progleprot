`timescale 1ns/1ps
module host_trace_replay #(
    parameter PROG_DEPTH = 128,
    parameter ADDR_W = 16
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       spi_sck,
    input  wire       spi_mosi,
    input  wire       spi_cs_n,
    output wire       spi_miso,
    output wire [7:0] pin_out,
    output wire [7:0] pin_oe,
    output wire       replay_active,
    output wire       replay_done,
    output wire       replay_error
);
    localparam PROG_ADDR_W = $clog2(PROG_DEPTH);

    wire host_ram_wr_en;
    wire [ADDR_W-1:0] host_ram_wr_addr;
    wire [15:0] host_ram_wr_data;
    wire host_start;
    wire [ADDR_W-1:0] host_program_words;
    wire [1:0] host_state;
    wire [PROG_ADDR_W-1:0] player_program_addr;
    wire [15:0] program_data;
    wire player_error;

    wire write_in_range = (host_ram_wr_addr < PROG_DEPTH);
    wire safe_write = host_ram_wr_en && write_in_range && !replay_active;
    wire write_during_playback = host_ram_wr_en && replay_active;

    host_if #(
        .ADDR_W(ADDR_W),
        .DATA_W(16)
    ) u_host_if (
        .clk(clk),
        .rst_n(rst_n),
        .spi_sck(spi_sck),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso),
        .spi_cs_n(spi_cs_n),
        .ram_wr_en(host_ram_wr_en),
        .ram_wr_addr(host_ram_wr_addr),
        .ram_wr_data(host_ram_wr_data),
        .seq_start(host_start),
        .seq_prog_len(host_program_words),
        .host_state(host_state)
    );

    prog_ram #(
        .DEPTH(PROG_DEPTH),
        .WIDTH(16),
        .ADDR_W(PROG_ADDR_W)
    ) u_program_ram (
        .clk(clk),
        .rst_n(rst_n),
        .host_wr_en(safe_write),
        .host_wr_addr(host_ram_wr_addr[PROG_ADDR_W-1:0]),
        .host_wr_data(host_ram_wr_data),
        .seq_rd_addr(player_program_addr),
        .seq_rd_data(program_data)
    );

    host_trace_player #(
        .PROG_DEPTH(PROG_DEPTH),
        .ADDR_W(PROG_ADDR_W)
    ) u_player (
        .clk(clk),
        .rst_n(rst_n),
        .start(host_start),
        .program_words(host_program_words),
        .host_write_during_playback(write_during_playback),
        .program_addr(player_program_addr),
        .program_data(program_data),
        .active(replay_active),
        .done(replay_done),
        .error(player_error),
        .pin_out(pin_out),
        .pin_oe(pin_oe)
    );

    assign replay_error = player_error;

    wire _unused = &{1'b0, host_state};
endmodule
