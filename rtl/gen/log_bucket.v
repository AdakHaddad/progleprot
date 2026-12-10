module log_bucket_hc (
    x,
    idx
);

    input [15:0] x;
    output [4:0] idx;

    wire _85;
    wire [3:0] _84;
    wire [4:0] _86;
    wire _81;
    wire [3:0] _80;
    wire [4:0] _82;
    wire _77;
    wire [3:0] _76;
    wire [4:0] _78;
    wire _73;
    wire [3:0] _72;
    wire [4:0] _74;
    wire _69;
    wire [3:0] _68;
    wire [4:0] _70;
    wire _65;
    wire [3:0] _64;
    wire [4:0] _66;
    wire _61;
    wire [3:0] _60;
    wire [4:0] _62;
    wire _57;
    wire [3:0] _56;
    wire [4:0] _58;
    wire _53;
    wire [3:0] _52;
    wire [4:0] _54;
    wire _49;
    wire [3:0] _48;
    wire [4:0] _50;
    wire _45;
    wire [3:0] _44;
    wire [4:0] _46;
    wire _41;
    wire [3:0] _40;
    wire [4:0] _42;
    wire _37;
    wire [3:0] _36;
    wire [4:0] _38;
    wire _33;
    wire [3:0] _32;
    wire [4:0] _34;
    wire _29;
    wire [3:0] _28;
    wire [4:0] _30;
    wire _23;
    wire [14:0] _22;
    wire [15:0] _24;
    wire _25;
    wire [3:0] _21;
    wire [4:0] _26;
    wire [4:0] _20;
    wire _19;
    wire [4:0] _27;
    wire _18;
    wire [4:0] _31;
    wire _17;
    wire [4:0] _35;
    wire _16;
    wire [4:0] _39;
    wire _15;
    wire [4:0] _43;
    wire _14;
    wire [4:0] _47;
    wire _13;
    wire [4:0] _51;
    wire _12;
    wire [4:0] _55;
    wire _11;
    wire [4:0] _59;
    wire _10;
    wire [4:0] _63;
    wire _9;
    wire [4:0] _67;
    wire _8;
    wire [4:0] _71;
    wire _7;
    wire [4:0] _75;
    wire _6;
    wire [4:0] _79;
    wire _5;
    wire [4:0] _83;
    wire [15:0] _2;
    wire _4;
    wire [4:0] _87;
    assign _85 = _2[14:14];
    assign _84 = 4'b1111;
    assign _86 = { _84,
                   _85 };
    assign _81 = _2[13:13];
    assign _80 = 4'b1110;
    assign _82 = { _80,
                   _81 };
    assign _77 = _2[12:12];
    assign _76 = 4'b1101;
    assign _78 = { _76,
                   _77 };
    assign _73 = _2[11:11];
    assign _72 = 4'b1100;
    assign _74 = { _72,
                   _73 };
    assign _69 = _2[10:10];
    assign _68 = 4'b1011;
    assign _70 = { _68,
                   _69 };
    assign _65 = _2[9:9];
    assign _64 = 4'b1010;
    assign _66 = { _64,
                   _65 };
    assign _61 = _2[8:8];
    assign _60 = 4'b1001;
    assign _62 = { _60,
                   _61 };
    assign _57 = _2[7:7];
    assign _56 = 4'b1000;
    assign _58 = { _56,
                   _57 };
    assign _53 = _2[6:6];
    assign _52 = 4'b0111;
    assign _54 = { _52,
                   _53 };
    assign _49 = _2[5:5];
    assign _48 = 4'b0110;
    assign _50 = { _48,
                   _49 };
    assign _45 = _2[4:4];
    assign _44 = 4'b0101;
    assign _46 = { _44,
                   _45 };
    assign _41 = _2[3:3];
    assign _40 = 4'b0100;
    assign _42 = { _40,
                   _41 };
    assign _37 = _2[2:2];
    assign _36 = 4'b0011;
    assign _38 = { _36,
                   _37 };
    assign _33 = _2[1:1];
    assign _32 = 4'b0010;
    assign _34 = { _32,
                   _33 };
    assign _29 = _2[0:0];
    assign _28 = 4'b0001;
    assign _30 = { _28,
                   _29 };
    assign _23 = 1'b0;
    assign _22 = _2[14:0];
    assign _24 = { _22,
                   _23 };
    assign _25 = _24[0:0];
    assign _21 = 4'b0000;
    assign _26 = { _21,
                   _25 };
    assign _20 = 5'b00000;
    assign _19 = _2[0:0];
    assign _27 = _19 ? _26 : _20;
    assign _18 = _2[1:1];
    assign _31 = _18 ? _30 : _27;
    assign _17 = _2[2:2];
    assign _35 = _17 ? _34 : _31;
    assign _16 = _2[3:3];
    assign _39 = _16 ? _38 : _35;
    assign _15 = _2[4:4];
    assign _43 = _15 ? _42 : _39;
    assign _14 = _2[5:5];
    assign _47 = _14 ? _46 : _43;
    assign _13 = _2[6:6];
    assign _51 = _13 ? _50 : _47;
    assign _12 = _2[7:7];
    assign _55 = _12 ? _54 : _51;
    assign _11 = _2[8:8];
    assign _59 = _11 ? _58 : _55;
    assign _10 = _2[9:9];
    assign _63 = _10 ? _62 : _59;
    assign _9 = _2[10:10];
    assign _67 = _9 ? _66 : _63;
    assign _8 = _2[11:11];
    assign _71 = _8 ? _70 : _67;
    assign _7 = _2[12:12];
    assign _75 = _7 ? _74 : _71;
    assign _6 = _2[13:13];
    assign _79 = _6 ? _78 : _75;
    assign _5 = _2[14:14];
    assign _83 = _5 ? _82 : _79;
    assign _2 = x;
    assign _4 = _2[15:15];
    assign _87 = _4 ? _86 : _83;
    assign idx = _87;

endmodule

// Parameter-compatible wrapper for existing Verilog testbenches (W=16, FRAC=1)
module log_bucket #(
    parameter W    = 16,
    parameter FRAC = 1
) (
    input  wire [W-1:0]              x,
    output wire [$clog2(W)+FRAC-1:0] idx
);
    log_bucket_hc u_hc (
        .x   (x),
        .idx (idx)
    );
endmodule
