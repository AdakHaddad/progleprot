module hello_counter (
    en,
    rst_n,
    clk,
    count
);

    input en;
    input rst_n;
    input clk;
    output [7:0] count;

    wire _2;
    wire [7:0] _11;
    wire _4;
    wire _10;
    wire _6;
    wire [7:0] _13;
    wire [7:0] _14;
    wire [7:0] _7;
    reg [7:0] _12;
    assign _2 = en;
    assign _11 = 8'b00000000;
    assign _4 = rst_n;
    assign _10 = ~ _4;
    assign _6 = clk;
    assign _13 = 8'b00000001;
    assign _14 = _12 + _13;
    assign _7 = _14;
    always @(posedge _6) begin
        if (_10)
            _12 <= _11;
        else
            if (_2)
                _12 <= _7;
    end
    assign count = _12;

endmodule
