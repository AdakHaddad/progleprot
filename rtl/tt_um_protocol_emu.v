/*
 * Protocol Discovery + Emulator Core - Tiny Tapeout IHP wrapper
 *
 * Wraps emu_top_ihp (CPU + 8xNCO/Timer + Pin Matrix + Host SPI + IHP SRAM + disc_top).
 *
 * Pin mapping (matches info.yaml):
 *   ui_in[7:0]  = pin_in[7:0]       (8 protocol input pins)
 *   uo_out[7:0] = pin_oe & pin_out  (8 protocol output pins)
 *   uio[0]      = SPI_SCK  (in)
 *   uio[1]      = SPI_MOSI (in)
 *   uio[2]      = SPI_CS_N (in)
 *   uio[3]      = SPI_MISO (out)
 *   uio[4]      = STATUS_RUN (out: cpu_running)
 *   uio[5]      = STATUS_ERR (out: cpu_error)
 *   uio[6]      = DISC_VALID (out: discovery model valid)
 *   uio[7]      = RESERVED (in)
 */

module tt_um_protocol_emu (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high)
    input  wire       ena,      // always 1 when the design is powered
    input  wire       clk,      // clock (50 MHz)
    input  wire       rst_n     // reset_n - low to reset
);
    localparam NUM_PINS = 8;

    wire [NUM_PINS-1:0] pin_out;
    wire [NUM_PINS-1:0] pin_oe;
    wire                spi_miso;
    wire                cpu_running;
    wire                cpu_error;
    wire [15:0]         dbg_reg_data;

    emu_top_ihp #(
        .NUM_PINS(NUM_PINS),
        .PROG_DEPTH(2048),
        .PROG_W(16),
        .ADDR_W(16)
    ) u_emu_ihp (
        .clk(clk),
        .rst_n(rst_n),
        .pin_in(ui_in),
        .pin_out(pin_out),
        .pin_oe(pin_oe),
        .spi_sck(uio_in[0]),
        .spi_mosi(uio_in[1]),
        .spi_miso(spi_miso),
        .spi_cs_n(uio_in[2]),
        .cpu_running(cpu_running),
        .cpu_error(cpu_error),
        .dbg_reg_idx(4'h8),  // MR[0] (status/valid/link_class/confidence)
        .dbg_reg_data(dbg_reg_data)
    );

    assign uo_out = pin_oe & pin_out;

    // uio[6]=disc_valid (MR[0][15]), uio[5]=cpu_error, uio[4]=cpu_running, uio[3]=spi_miso
    assign uio_out = {1'b0, dbg_reg_data[15], cpu_error, cpu_running, spi_miso, 3'b000};
    assign uio_oe  = 8'b0111_1000;

    wire _unused = &{ena, 1'b0, uio_in[7:3], dbg_reg_data[14:0]};
endmodule
