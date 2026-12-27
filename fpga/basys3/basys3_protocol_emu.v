/*
 * Basys3 Protocol Emulator Demo
 * Artix-7 XC7A35T @ 100MHz
 * 
 * Connections:
 * - PMOD JA: 8 I/O pins (pin_in/out/oe)
 * - UART: USB-UART bridge (host firmware loading)
 * - LEDs: Status (cpu_running, cpu_error, pin activity)
 * - BTN0: Reset
 * - SW[7:0]: Optional pin input override
 */
module basys3_protocol_emu #(
    parameter NUM_PINS = 8,
    parameter PROG_DEPTH = 2048,
    parameter PROG_W = 16,
    parameter ADDR_W = 16,
    parameter CLK_FREQ_HZ = 100_000_000,
    parameter TARGET_FREQ_HZ = 50_000_000,
    parameter DISC_CAPTURE_CYCLES = 524288
) (
    input  wire                    clk_100mhz,    // Basys3 100MHz clock
    input  wire                    btn0,          // Reset (active high)
    input  wire [15:0]             sw,            // Switches
    output wire [15:0]             led,           // LEDs
    
    // PMOD JA (8 pins) - main I/O
    inout  wire [7:0]              ja,
    
    // PMOD JB (optional - for AXI I2S or extra I/O)
    inout  wire [7:0]              jb,
    
    // UART (USB-UART bridge)
    input  wire                    uart_rx,
    output wire                    uart_tx
);

    // ------------------------------------------------------------------------
    // Clock Generation (100MHz -> 50MHz)
    // ------------------------------------------------------------------------
    reg clk_50mhz = 1'b0;
    always @(posedge clk_100mhz) begin
        clk_50mhz <= ~clk_50mhz;
    end
    
    wire clk = clk_50mhz;
    // Discovery uses a separate 25 MHz clock to meet the inference path timing.
    reg clk_25mhz = 1'b0;
    always @(posedge clk_50mhz) clk_25mhz <= ~clk_25mhz;
    wire rst_n = ~btn0;

    // ------------------------------------------------------------------------
    // PMOD IO Buffers
    // ------------------------------------------------------------------------
    wire [NUM_PINS-1:0] pmod_ja_in;
    wire [NUM_PINS-1:0] pmod_ja_out;
    wire [NUM_PINS-1:0] pmod_ja_oe;
    
    genvar i;
    generate
        for (i = 0; i < NUM_PINS; i = i + 1) begin : pmod_io
            IOBUF iobuf_inst (
                .IO  (ja[i]),
                .O   (pmod_ja_in[i]),
                .I   (pmod_ja_out[i]),
                .T   (~pmod_ja_oe[i])
            );
        end
    endgenerate

    // ------------------------------------------------------------------------
    // UART Host Interface (for firmware loading via USB-UART)
    // ------------------------------------------------------------------------
    reg [ADDR_W-1:0]   host_wr_addr;
    reg [PROG_W-1:0]   host_wr_data;
    reg                host_wr_en;
    reg                host_seq_start;
    reg [ADDR_W-1:0]   host_seq_prog_len;
    wire [1:0]         host_state;
    
    // Simple UART receiver for host commands
    // Write: [CMD:8][ADDR_H:8][ADDR_L:8][DATA_H:8][DATA_L:8]
    // Start: [CMD:8][LEN_H:8][LEN_L:8]
    // Read: [CMD:8][INDEX:8]
    
    wire [7:0] uart_rx_data;
    wire       uart_rx_valid;
    reg  [7:0] uart_tx_data;
    reg        uart_tx_valid;
    wire       uart_tx_ready;
    reg  [2:0] tx_resp_state;
    reg [15:0] tx_word_buf;
    reg        uart_dbg_sel;
    reg  [3:0] uart_dbg_idx;
    
    uart_rx #(
        .CLK_FREQ_HZ(TARGET_FREQ_HZ),
        .BAUD_RATE(115200)
    ) u_uart_rx (
        .clk(clk),
        .rst_n(rst_n),
        .rx(uart_rx),
        .data(uart_rx_data),
        .valid(uart_rx_valid)
    );
    
    uart_tx #(
        .CLK_FREQ_HZ(TARGET_FREQ_HZ),
        .BAUD_RATE(115200)
    ) u_uart_tx (
        .clk(clk),
        .rst_n(rst_n),
        .data(uart_tx_data),
        .valid(uart_tx_valid),
        .tx(uart_tx),
        .ready(uart_tx_ready)
    );
    
    // UART command parser
    reg [2:0] uart_state;
    reg disc_capture_start;
    reg i2s_arm, i2s_read_sel;
    reg [8:0] i2s_roles;
    reg [5:0] i2s_rd_idx;
    wire [15:0] i2s_rd_data;
    i2s_capture u_i2s_capture (
        .clk(clk), .rst_n(rst_n), .pins(jb), .arm(i2s_arm),
        .roles(i2s_roles), .rd_idx(i2s_rd_idx), .rd_data(i2s_rd_data)
    );
    reg disc_clear, disc_eval;
    reg [31:0] disc_capture_count;
    reg disc_arm_sync1, disc_arm_sync2, disc_arm_seen;
    reg [7:0] jb_sync1, jb_sync2;
    wire [3:0] dbg_reg_idx;
    wire [15:0] dbg_reg_data;
    wire [15:0] board_disc_data;
    wire board_disc_valid, board_disc_unknown, board_disc_done;

    // JB is input-only. The detector observes physical signals independently
    // of the JA emulator outputs. Capture is armed by UART command 0x04.
    disc_top u_board_discovery (
        .clk(clk_25mhz), .rst_n(rst_n), .pin_in(jb_sync2),
        .clear(disc_clear), .eval_start(disc_eval),
        .mr_rd_idx(dbg_reg_idx[2:0]), .mr_rd_data(board_disc_data),
        .disc_valid(board_disc_valid), .disc_unknown(board_disc_unknown),
        .disc_done(board_disc_done)
    );

    // Transfer the arm event as a toggle. Synchronize the asynchronous Pmod
    // inputs before sampling. Model words are read only after capture settles.
    always @(posedge clk_25mhz or negedge rst_n) begin
        if (!rst_n) begin
            disc_arm_sync1 <= 0;
            disc_arm_sync2 <= 0;
            disc_arm_seen <= 0;
            jb_sync1 <= 0;
            jb_sync2 <= 0;
            disc_clear <= 1'b0;
            disc_eval <= 1'b0;
            disc_capture_count <= 0;
        end else begin
            disc_arm_sync1 <= disc_capture_start;
            disc_arm_sync2 <= disc_arm_sync1;
            jb_sync1 <= jb;
            jb_sync2 <= jb_sync1;
            disc_clear <= (disc_arm_sync2 != disc_arm_seen);
            disc_eval <= 1'b0;
            if (disc_arm_sync2 != disc_arm_seen) begin
                disc_arm_seen <= disc_arm_sync2;
                disc_capture_count <= DISC_CAPTURE_CYCLES;
            end else if (disc_capture_count != 0) begin
                disc_capture_count <= disc_capture_count - 1'b1;
                if (disc_capture_count == 1)
                    disc_eval <= 1'b1;
            end
        end
    end
    reg [7:0] uart_cmd;
    reg [15:0] uart_addr;
    reg [15:0] uart_data;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            disc_capture_start <= 1'b0;
            i2s_arm <= 1'b0;
            i2s_read_sel <= 1'b0;
            i2s_roles <= 0;
            i2s_rd_idx <= 0;
            uart_state <= 0;
            host_wr_en <= 0;
            host_wr_addr <= 0;
            host_wr_data <= 0;
            host_seq_start <= 0;
            host_seq_prog_len <= 0;
            uart_tx_data <= 8'h00;
            uart_tx_valid <= 1'b0;
            tx_resp_state <= 3'd0;
            tx_word_buf <= 16'h0000;
            uart_dbg_sel <= 1'b0;
            uart_dbg_idx <= 4'h0;
        end else begin
            host_wr_en <= 0;
            host_seq_start <= 0;
            uart_tx_valid <= 1'b0;
            i2s_arm <= 1'b0;

            // UART TX response state machine for CMD 0x03 (Read Debug / Model Record)
            case (tx_resp_state)
                3'd1: begin // 1 cycle after uart_dbg_idx set: latch dbg_reg_data
                    tx_word_buf <= i2s_read_sel ? i2s_rd_data : dbg_reg_data;
                    uart_dbg_sel <= 1'b0;
                    tx_resp_state <= 3'd2;
                end
                3'd2: begin // Send DATA_H when uart_tx is ready
                    if (uart_tx_ready) begin
                        uart_tx_data <= tx_word_buf[15:8];
                        uart_tx_valid <= 1'b1;
                        tx_resp_state <= 3'd3;
                    end
                end
                3'd3: begin // Wait for uart_tx to accept DATA_H (ready drops)
                    if (!uart_tx_ready)
                        tx_resp_state <= 3'd4;
                end
                3'd4: begin // Send DATA_L once DATA_H finishes
                    if (uart_tx_ready) begin
                        uart_tx_data <= tx_word_buf[7:0];
                        uart_tx_valid <= 1'b1;
                        tx_resp_state <= 3'd0;
                    end
                end
                default: ;
            endcase
            
            if (uart_rx_valid) begin
                case (uart_state)
                    0: begin // CMD
                        uart_cmd <= uart_rx_data;
                        uart_state <= 1;
                    end
                    1: begin // ADDR_H
                        uart_addr[15:8] <= uart_rx_data;
                        uart_state <= 2;
                    end
                    2: begin // ADDR_L
                        uart_addr[7:0] <= uart_rx_data;
                        if (uart_cmd == 8'h02) begin
                            host_seq_prog_len <= {uart_addr[15:8], uart_rx_data};
                            host_seq_start <= 1'b1;
                            uart_state <= 0;
                        end else if (uart_cmd == 8'h05) begin
                            i2s_roles <= {uart_addr[8], uart_rx_data};
                            i2s_arm <= 1'b1;
                            uart_state <= 0;
                        end else if (uart_cmd == 8'h06) begin
                            i2s_read_sel <= 1'b1;
                            i2s_rd_idx <= uart_rx_data[5:0];
                            tx_resp_state <= 3'd1;
                            uart_state <= 0;
                        end else if (uart_cmd == 8'h04) begin
                            disc_capture_start <= ~disc_capture_start;
                            uart_state <= 0;
                        end else if (uart_cmd == 8'h03) begin
                            i2s_read_sel <= 1'b0;
                            uart_dbg_sel <= 1'b1;
                            uart_dbg_idx <= uart_rx_data[3:0];
                            tx_resp_state <= 3'd1;
                            uart_state <= 0;
                        end else begin
                            uart_state <= 3;
                        end
                    end
                    3: begin // DATA_H
                        uart_data[15:8] <= uart_rx_data;
                        uart_state <= 4;
                    end
                    4: begin // DATA_L
                        uart_data[7:0] <= uart_rx_data;
                        uart_state <= 0;
                        
                        case (uart_cmd)
                            8'h01: begin // Write RAM
                                host_wr_en <= 1;
                                host_wr_addr <= uart_addr;
                                host_wr_data <= {uart_data[15:8], uart_rx_data};
                            end
                        endcase
                    end
                endcase
            end
        end
    end

    // ------------------------------------------------------------------------
    // Protocol Emulator Core
    // ------------------------------------------------------------------------
    wire [NUM_PINS-1:0] pin_out;
    wire [NUM_PINS-1:0] pin_oe;
    wire                cpu_running;
    wire                cpu_error;
    wire [15:0]         cpu_debug_data;
    
    emu_top #(
        .USE_EXTERNAL_HOST(1),
        .ENABLE_DISCOVERY(0),
        .NUM_PINS(NUM_PINS),
        .PROG_DEPTH(PROG_DEPTH),
        .PROG_W(PROG_W),
        .ADDR_W(ADDR_W)
    ) u_emu_top (
        .clk(clk),
        .rst_n(rst_n),
        .pin_in(pmod_ja_in),
        .pin_out(pmod_ja_out),
        .pin_oe(pmod_ja_oe),
        .spi_sck(host_wr_addr[0]),      // Not used with UART host - repurpose for debug
        .spi_mosi(host_wr_data[0]),
        .spi_miso(),
        .spi_cs_n(1'b1),
        .ext_host_wr_en(host_wr_en),
        .ext_host_wr_addr(host_wr_addr),
        .ext_host_wr_data(host_wr_data),
        .ext_host_start(host_seq_start),
        .ext_host_prog_len(host_seq_prog_len),
        .cpu_running(cpu_running),
        .cpu_error(cpu_error),
        .dbg_reg_idx(dbg_reg_idx),
        .dbg_reg_data(cpu_debug_data)
    );
    
    // UART commands now drive the emu_top program RAM and CPU start interface.
    
    // ------------------------------------------------------------------------
    // Status LEDs
    // ------------------------------------------------------------------------
    // LED[0] = CPU running
    // LED[1] = CPU error
    // LED[7:2] = Pin activity (output)
    // LED[15:8] = Pin input state
    assign led[0] = cpu_running;
    assign led[1] = cpu_error;
    assign led[7:2] = pmod_ja_out[5:0];
    assign led[15:8] = pmod_ja_in;
    
    // Debug register select via UART CMD 0x03 or switches
    assign dbg_reg_idx = uart_dbg_sel ? uart_dbg_idx : sw[3:0];
    assign dbg_reg_data = dbg_reg_idx[3] ? board_disc_data : cpu_debug_data;

    // ------------------------------------------------------------------------
    // Optional: AXI-Lite Interface for Custom Modules (JX PMOD)
    // ------------------------------------------------------------------------
    // JX PMOD can connect to custom AXI I2S module
    // Expose AXI-Lite signals on JB PMOD
    wire        axi_aclk = clk;
    wire        axi_aresetn = rst_n;
    wire [31:0] axi_awaddr;
    wire        axi_awvalid;
    wire        axi_awready;
    wire [31:0] axi_wdata;
    wire [3:0]  axi_wstrb;
    wire        axi_wvalid;
    wire        axi_wready;
    wire [1:0]  axi_bresp;
    wire        axi_bvalid;
    wire        axi_bready;
    wire [31:0] axi_araddr;
    wire        axi_arvalid;
    wire        axi_arready;
    wire [31:0] axi_rdata;
    wire [1:0]  axi_rresp;
    wire        axi_rvalid;
    wire        axi_rready;
    
    // For now, tie off AXI (connect your AXI I2S here)
    assign axi_awready = 1'b0;
    assign axi_wready = 1'b0;
    assign axi_bvalid = 1'b0;
    assign axi_bresp = 2'b00;
    assign axi_arready = 1'b0;
    assign axi_rvalid = 1'b0;
    assign axi_rdata = 32'h0;
    assign axi_rresp = 2'b00;

endmodule


// -----------------------------------------------------------------------------
// Simple UART RX (115200 baud)
// -----------------------------------------------------------------------------
module uart_rx #(
    parameter CLK_FREQ_HZ = 50_000_000,
    parameter BAUD_RATE = 115200
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx,
    output reg  [7:0] data,
    output reg        valid
);
    localparam DIVISOR = CLK_FREQ_HZ / BAUD_RATE;
    localparam DIV_W = $clog2(DIVISOR);
    
    reg [DIV_W-1:0] baud_cnt;
    reg [3:0] bit_idx;
    reg [1:0] state;
    reg rx_d1, rx_d2;
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_d1 <= 1'b1;
            rx_d2 <= 1'b1;
            state <= 0;
            baud_cnt <= 0;
            bit_idx <= 0;
            data <= 0;
            valid <= 0;
        end else begin
            rx_d1 <= rx;
            rx_d2 <= rx_d1;
            valid <= 0;
            
            case (state)
                0: begin // Wait for start bit
                    if (rx_d2 && !rx_d1) begin // Falling edge: idle high to start low
                        state <= 3;
                        baud_cnt <= 0;
                        bit_idx <= 0;
                    end
                end
                3: begin // Validate the start bit at its midpoint
                    if (baud_cnt == (DIVISOR / 2) - 1) begin
                        baud_cnt <= 0;
                        if (!rx_d2) state <= 1;
                        else state <= 0;
                    end else begin
                        baud_cnt <= baud_cnt + 1;
                    end
                end
                1: begin // Receive 8 data bits
                    if (baud_cnt == DIVISOR - 1) begin
                        baud_cnt <= 0;
                        data[bit_idx] <= rx_d2;
                        if (bit_idx == 7)
                            state <= 2;
                        else
                            bit_idx <= bit_idx + 1;
                    end else begin
                        baud_cnt <= baud_cnt + 1;
                    end
                end
                2: begin // Stop bit
                    if (baud_cnt == DIVISOR - 1) begin
                        state <= 0;
                        valid <= 1;
                    end else begin
                        baud_cnt <= baud_cnt + 1;
                    end
                end
            endcase
        end
    end
endmodule


// -----------------------------------------------------------------------------
// Simple UART TX (115200 baud)
// -----------------------------------------------------------------------------
module uart_tx #(
    parameter CLK_FREQ_HZ = 50_000_000,
    parameter BAUD_RATE = 115200
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] data,
    input  wire       valid,
    output reg        tx,
    output reg        ready
);
    localparam DIVISOR = CLK_FREQ_HZ / BAUD_RATE;
    localparam DIV_W = $clog2(DIVISOR);
    
    reg [DIV_W-1:0] baud_cnt;
    reg [3:0] bit_idx;
    reg [1:0] state;
    reg [9:0] shift_reg; // start + 8 data + stop
    
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= 0;
            baud_cnt <= 0;
            bit_idx <= 0;
            shift_reg <= 10'h3FF;
            tx <= 1'b1;
            ready <= 1'b1;
        end else begin
            case (state)
                0: begin // Idle
                    tx <= 1'b1;
                    ready <= 1'b1;
                    if (valid) begin
                        shift_reg <= {1'b1, data, 1'b0}; // stop, data, start
                        state <= 1;
                        baud_cnt <= 0;
                        bit_idx <= 0;
                        ready <= 1'b0;
                    end
                end
                1: begin // Transmit
                    tx <= shift_reg[bit_idx];
                    if (baud_cnt == DIVISOR - 1) begin
                        baud_cnt <= 0;
                        if (bit_idx == 9)
                            state <= 0;
                        else
                            bit_idx <= bit_idx + 1;
                    end else begin
                        baud_cnt <= baud_cnt + 1;
                    end
                end
            endcase
        end
    end
endmodule
