`timescale 1ns/1ps

module tb_basys3;
    // Clock and reset
    reg clk_100mhz;
    reg btn0;
    reg [15:0] sw;
    wire [15:0] led;
    
    // PMOD JA (8 pins)
    wire [7:0] ja;
    reg [7:0] ja_in;
    wire [7:0] ja_out;
    wire [7:0] ja_oe;
    
    // PMOD JB (8 pins) - I2S
    wire [7:0] jb;
    
    // UART
    reg uart_rx;
    wire uart_tx;
    
    // SPI flash
    wire spi_cs_n;
    wire spi_sck;
    wire spi_mosi;
    reg spi_miso;
    
    // PMOD IO simulation
    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : pmod_ja_io
            assign ja[i] = ja_oe[i] ? ja_out[i] : 1'bz;
            assign ja_in[i] = ja_oe[i] ? 1'bz : ja[i];
        end
    endgenerate
    
    // DUT
    basys3_protocol_emu u_dut (
        .clk_100mhz(clk_100mhz),
        .btn0(btn0),
        .sw(sw),
        .led(led),
        .ja(ja),
        .jb(jb),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx),
        .spi_cs_n(spi_cs_n),
        .spi_sck(spi_sck),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso)
    );
    
    // Clock generation
    initial clk_100mhz = 0;
    always #5 clk_100mhz = ~clk_100mhz; // 100MHz
    
    // Test stimulus
    initial begin
        // Initialize
        btn0 = 1;
        sw = 0;
        uart_rx = 1;
        spi_miso = 1;
        ja_in = 8'h00;
        
        #100;
        btn0 = 0; // Release reset
        
        #1000;
        
        // Test: Send UART command to write program RAM
        // CMD=0x01, ADDR=0x0000, DATA=0x1234
        send_uart_byte(8'h01); // CMD: Write RAM
        send_uart_byte(8'h00); // ADDR_H
        send_uart_byte(8'h00); // ADDR_L
        send_uart_byte(8'h12); // DATA_H
        send_uart_byte(8'h34); // DATA_L
        
        #1000;
        
        // Start CPU with program length 10
        send_uart_byte(8'h02); // CMD: Start CPU
        send_uart_byte(8'h00); // LEN_H
        send_uart_byte(8'h0A); // LEN_L (10 instructions)
        
        #10000;
        
        $display("Test complete");
        $display("LED status: %h", led);
        $display("JA out: %h, JA oe: %h", u_dut.pmod_ja_out, u_dut.pmod_ja_oe);
        $finish;
    end
    
    // UART send task
    task send_uart_byte(input [7:0] byte_val);
        integer i;
        begin
            // Start bit
            uart_rx = 0;
            #8680; // 115200 baud @ 100MHz sim
            
            // 8 data bits
            for (i = 0; i < 8; i = i + 1) begin
                uart_rx = byte_val[i];
                #8680;
            end
            
            // Stop bit
            uart_rx = 1;
            #8680;
            
            #10000; // Inter-byte gap
        end
    endtask
    
endmodule
