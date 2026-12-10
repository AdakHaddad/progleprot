module edge_interval_hc (
    rst_n,
    clk,
    signal_in,
    event_valid,
    interval_cycles,
    idle,
    level
);

    input rst_n;
    input clk;
    input signal_in;
    output event_valid;
    output [15:0] interval_cycles;
    output idle;
    output level;

    wire _25;
    wire _1;
    reg _26;
    wire _41;
    wire _42;
    wire _43;
    wire _3;
    reg _46;
    wire [15:0] _48;
    wire [15:0] _53;
    wire [15:0] _54;
    wire [15:0] _5;
    reg [15:0] _49;
    wire [15:0] _39;
    wire _40;
    wire _60;
    wire [15:0] _35;
    wire [15:0] _58;
    wire [15:0] _56;
    wire [15:0] _57;
    wire [15:0] _59;
    wire [15:0] _7;
    reg [15:0] _34;
    wire _36;
    wire _37;
    wire _61;
    wire _62;
    wire _8;
    reg _52;
    wire _66;
    wire gnd;
    wire _9;
    reg _29;
    wire vdd;
    wire _11;
    wire _13;
    wire _15;
    wire _16;
    reg _65;
    wire _17;
    reg _23;
    wire _30;
    wire _31;
    wire _67;
    wire _18;
    reg _70;
    assign _25 = 1'b0;
    assign _1 = _23;
    always @(posedge _13 or negedge _11) begin
        if (_11 == 0)
            _26 <= _25;
        else
            _26 <= _1;
    end
    assign _41 = _40 ? vdd : gnd;
    assign _42 = _37 ? _41 : gnd;
    assign _43 = _31 ? gnd : _42;
    assign _3 = _43;
    always @(posedge _13 or negedge _11) begin
        if (_11 == 0)
            _46 <= _25;
        else
            _46 <= _3;
    end
    assign _48 = 16'b0000000000000000;
    assign _53 = _52 ? _34 : _49;
    assign _54 = _31 ? _53 : _49;
    assign _5 = _54;
    always @(posedge _13 or negedge _11) begin
        if (_11 == 0)
            _49 <= _48;
        else
            _49 <= _5;
    end
    assign _39 = 16'b1111111111111110;
    assign _40 = _34 == _39;
    assign _60 = _40 ? gnd : _52;
    assign _35 = 16'b1111111111111111;
    assign _58 = 16'b0000000000000001;
    assign _56 = _34 + _58;
    assign _57 = _37 ? _56 : _34;
    assign _59 = _31 ? _58 : _57;
    assign _7 = _59;
    always @(posedge _13 or negedge _11) begin
        if (_11 == 0)
            _34 <= _48;
        else
            _34 <= _7;
    end
    assign _36 = _34 == _35;
    assign _37 = ~ _36;
    assign _61 = _37 ? _60 : _52;
    assign _62 = _31 ? vdd : _61;
    assign _8 = _62;
    always @(posedge _13 or negedge _11) begin
        if (_11 == 0)
            _52 <= _25;
        else
            _52 <= _8;
    end
    assign _66 = _52 ? vdd : gnd;
    assign gnd = 1'b0;
    assign _9 = _23;
    always @(posedge _13 or negedge _11) begin
        if (_11 == 0)
            _29 <= _25;
        else
            _29 <= _9;
    end
    assign vdd = 1'b1;
    assign _11 = rst_n;
    assign _13 = clk;
    assign _15 = signal_in;
    assign _16 = _15;
    always @(posedge _13 or negedge _11) begin
        if (_11 == 0)
            _65 <= _25;
        else
            _65 <= _16;
    end
    assign _17 = _65;
    always @(posedge _13 or negedge _11) begin
        if (_11 == 0)
            _23 <= _25;
        else
            _23 <= _17;
    end
    assign _30 = _23 == _29;
    assign _31 = ~ _30;
    assign _67 = _31 ? _66 : gnd;
    assign _18 = _67;
    always @(posedge _13 or negedge _11) begin
        if (_11 == 0)
            _70 <= _25;
        else
            _70 <= _18;
    end
    assign event_valid = _70;
    assign interval_cycles = _49;
    assign idle = _46;
    assign level = _26;

endmodule

// Parameter-compatible wrapper for existing Verilog testbenches (CNT_W=16)
module edge_interval #(
    parameter CNT_W = 16
) (
    input  wire             clk,
    input  wire             rst_n,
    input  wire             signal_in,
    output wire             event_valid,
    output wire [CNT_W-1:0] interval_cycles,
    output wire             idle,
    output wire             level
);
    edge_interval_hc u_hc (
        .clk             (clk),
        .rst_n           (rst_n),
        .signal_in       (signal_in),
        .event_valid     (event_valid),
        .interval_cycles (interval_cycles),
        .idle            (idle),
        .level           (level)
    );
endmodule
