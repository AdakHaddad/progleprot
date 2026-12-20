module pin_matrix_props #(
    parameter NUM_PINS = 8
) (
    input wire                 clk,
    input wire                 rst_n,
    input wire                 wr_en,
    input wire [3:0]           wr_addr,
    input wire [15:0]          wr_data,
    input wire [NUM_PINS-1:0]  cpu_pin_out,
    input wire [NUM_PINS-1:0]  cpu_pin_dir,
    input wire [NUM_PINS-1:0]  timer_nco_clk,
    input wire [NUM_PINS-1:0]  timer_pwm_out,
    input wire [NUM_PINS-1:0]  pin_in
);
    wire [15:0]         rd_data;
    wire [NUM_PINS-1:0] pin_out;
    wire [NUM_PINS-1:0] pin_oe;
    wire [NUM_PINS-1:0] pin_rise;
    wire [NUM_PINS-1:0] pin_fall;

    pin_matrix #(.NUM_PINS(NUM_PINS)) dut (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .wr_addr(wr_addr),
        .wr_data(wr_data),
        .rd_data(rd_data),
        .cpu_pin_out(cpu_pin_out),
        .cpu_pin_dir(cpu_pin_dir),
        .timer_nco_clk(timer_nco_clk),
        .timer_pwm_out(timer_pwm_out),
        .pin_in(pin_in),
        .pin_out(pin_out),
        .pin_oe(pin_oe),
        .pin_rise(pin_rise),
        .pin_fall(pin_fall)
    );

    reg f_past_valid = 1'b0;
    always @(posedge clk) f_past_valid <= 1'b1;

    // Safety property 1: disabled pins are forced tri-state with zero output
    always @(*) begin
        assert((~pin_oe & pin_out) == {NUM_PINS{1'b0}});
    end

    // Safety property 2: reset forces all pins to high-Z (oe == 0)
    always @(posedge clk) begin
        if (f_past_valid && !$past(rst_n)) begin
            assert(pin_oe == {NUM_PINS{1'b0}});
            assert(pin_out == {NUM_PINS{1'b0}});
        end
    end
endmodule
