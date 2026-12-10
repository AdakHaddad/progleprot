module async_framer (
    msb_first,
    parity_en,
    word_bits_m1,
    parity_odd,
    bit_period,
    stop_bits_2,
    rst_n,
    clk,
    signal_in,
    clear,
    word_valid,
    word_data,
    frame_err,
    frames_ok,
    frames_err
);

    input msb_first;
    input parity_en;
    input [3:0] word_bits_m1;
    input parity_odd;
    input [15:0] bit_period;
    input stop_bits_2;
    input rst_n;
    input clk;
    input signal_in;
    input clear;
    output word_valid;
    output [15:0] word_data;
    output frame_err;
    output [7:0] frames_ok;
    output [7:0] frames_err;

    wire [7:0] _50;
    wire [7:0] _82;
    wire [7:0] _83;
    wire [7:0] _84;
    wire [7:0] _71;
    wire [7:0] _72;
    wire [7:0] _73;
    wire [7:0] _63;
    wire [7:0] _64;
    wire [7:0] _60;
    wire _61;
    wire _62;
    wire [7:0] _65;
    wire [7:0] _66;
    wire [7:0] _67;
    wire _48;
    wire [7:0] _68;
    wire _46;
    wire [7:0] _74;
    wire _44;
    wire [7:0] _85;
    wire [7:0] _87;
    wire [7:0] _1;
    reg [7:0] _51;
    wire [7:0] _102;
    wire [7:0] _103;
    wire [7:0] _104;
    wire [7:0] _105;
    wire [7:0] _97;
    wire _94;
    wire _95;
    wire [7:0] _98;
    wire [7:0] _99;
    wire [7:0] _100;
    wire _89;
    wire [7:0] _101;
    wire _88;
    wire [7:0] _106;
    wire [7:0] _108;
    wire [7:0] _3;
    reg [7:0] _92;
    wire _124;
    wire _119;
    wire _120;
    wire _116;
    wire _117;
    wire _113;
    wire _114;
    wire _111;
    wire _115;
    wire _110;
    wire _118;
    wire _109;
    wire _121;
    wire _122;
    wire _5;
    reg _125;
    wire [15:0] _178;
    wire [15:0] _183;
    wire [15:0] _184;
    wire [15:0] _185;
    wire [15:0] _170;
    wire [15:0] _171;
    wire [14:0] _161;
    wire [15:0] _162;
    wire [7:0] _156;
    wire [15:0] _158;
    wire [3:0] _153;
    wire [11:0] _152;
    wire [15:0] _154;
    wire [1:0] _149;
    wire [13:0] _148;
    wire [15:0] _150;
    wire [14:0] _144;
    wire [15:0] _146;
    wire [14:0] _142;
    wire [15:0] _143;
    wire _141;
    wire [15:0] _147;
    wire _140;
    wire [15:0] _151;
    wire _139;
    wire [15:0] _155;
    wire _138;
    wire [15:0] _159;
    wire [15:0] _160;
    wire _8;
    wire [15:0] _163;
    wire [15:0] _164;
    wire _129;
    wire [15:0] _165;
    wire _127;
    wire [15:0] _172;
    wire [15:0] _174;
    wire [15:0] _9;
    reg [15:0] _132;
    wire [15:0] _180;
    wire [15:0] _181;
    wire _176;
    wire [15:0] _182;
    wire _175;
    wire [15:0] _186;
    wire [15:0] _187;
    wire [15:0] _10;
    reg [15:0] _179;
    wire _307;
    wire _308;
    wire _309;
    wire _304;
    wire _305;
    wire _303;
    wire _306;
    wire [2:0] _40;
    wire [2:0] _297;
    wire [2:0] _298;
    wire [2:0] _293;
    wire [2:0] _294;
    wire [2:0] _295;
    wire [2:0] _287;
    wire [2:0] _286;
    wire _13;
    wire [2:0] _288;
    wire [3:0] _15;
    wire [3:0] _197;
    wire [3:0] _198;
    wire [3:0] _191;
    wire [3:0] _192;
    wire [3:0] _193;
    wire [3:0] _194;
    wire _189;
    wire [3:0] _195;
    wire _188;
    wire [3:0] _199;
    wire [3:0] _201;
    wire [3:0] _16;
    reg [3:0] _137;
    wire _190;
    wire [2:0] _289;
    wire [2:0] _290;
    wire _18;
    wire gnd;
    wire _207;
    wire _208;
    wire _204;
    wire _205;
    wire _203;
    wire _206;
    wire _202;
    wire _209;
    wire _210;
    wire _19;
    reg _79;
    wire _80;
    wire _81;
    wire [2:0] _283;
    wire [2:0] _284;
    wire [2:0] _276;
    wire [2:0] _277;
    wire [2:0] _278;
    wire [2:0] _279;
    wire [2:0] _271;
    wire [15:0] _257;
    wire [14:0] _255;
    wire [15:0] _256;
    wire [15:0] _258;
    wire [15:0] _251;
    wire _252;
    wire _249;
    wire _20;
    reg _248;
    wire _250;
    wire _253;
    wire [15:0] _259;
    wire _168;
    wire [15:0] _243;
    wire [15:0] _242;
    wire _167;
    wire [15:0] _244;
    wire [15:0] _238;
    wire _134;
    wire [15:0] _239;
    wire [15:0] _234;
    wire _76;
    wire [15:0] _235;
    wire [15:0] _22;
    wire [15:0] _228;
    wire _24;
    wire [15:0] _229;
    wire vdd;
    wire _26;
    wire _28;
    wire _30;
    wire _31;
    reg _213;
    wire _32;
    reg _59;
    wire [15:0] _230;
    wire [15:0] _226;
    wire _70;
    wire [15:0] _231;
    wire [15:0] _222;
    wire [15:0] _223;
    wire _220;
    wire [15:0] _224;
    wire _219;
    wire [15:0] _232;
    wire _218;
    wire [15:0] _236;
    wire _217;
    wire [15:0] _240;
    wire _216;
    wire [15:0] _245;
    wire _215;
    wire [15:0] _260;
    wire [15:0] _262;
    wire [15:0] _33;
    reg [15:0] _54;
    wire _56;
    wire [2:0] _272;
    wire _268;
    wire [2:0] _273;
    wire _267;
    wire [2:0] _280;
    wire _266;
    wire [2:0] _285;
    wire _265;
    wire [2:0] _291;
    wire _264;
    wire [2:0] _296;
    wire _263;
    wire [2:0] _299;
    wire [2:0] _301;
    wire [2:0] _34;
    reg [2:0] _42;
    wire _302;
    wire _310;
    wire _36;
    wire _311;
    wire _37;
    reg _314;
    assign _50 = 8'b00000000;
    assign _82 = _62 ? _64 : _51;
    assign _83 = _81 ? _51 : _82;
    assign _84 = _76 ? _83 : _51;
    assign _71 = _62 ? _64 : _51;
    assign _72 = _59 ? _51 : _71;
    assign _73 = _70 ? _72 : _51;
    assign _63 = 8'b00000001;
    assign _64 = _51 + _63;
    assign _60 = 8'b11111111;
    assign _61 = _51 == _60;
    assign _62 = ~ _61;
    assign _65 = _62 ? _64 : _51;
    assign _66 = _59 ? _51 : _65;
    assign _67 = _56 ? _66 : _51;
    assign _48 = _42 == _276;
    assign _68 = _48 ? _67 : _51;
    assign _46 = _42 == _286;
    assign _74 = _46 ? _73 : _68;
    assign _44 = _42 == _287;
    assign _85 = _44 ? _84 : _74;
    assign _87 = _36 ? _50 : _85;
    assign _1 = _87;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _51 <= _50;
        else
            _51 <= _1;
    end
    assign _102 = _95 ? _97 : _92;
    assign _103 = _24 ? _92 : _102;
    assign _104 = _59 ? _103 : _92;
    assign _105 = _70 ? _104 : _92;
    assign _97 = _92 + _63;
    assign _94 = _92 == _60;
    assign _95 = ~ _94;
    assign _98 = _95 ? _97 : _92;
    assign _99 = _59 ? _98 : _92;
    assign _100 = _56 ? _99 : _92;
    assign _89 = _42 == _276;
    assign _101 = _89 ? _100 : _92;
    assign _88 = _42 == _286;
    assign _106 = _88 ? _105 : _101;
    assign _108 = _36 ? _50 : _106;
    assign _3 = _108;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _92 <= _50;
        else
            _92 <= _3;
    end
    assign _124 = 1'b0;
    assign _119 = _81 ? gnd : vdd;
    assign _120 = _76 ? _119 : gnd;
    assign _116 = _59 ? gnd : vdd;
    assign _117 = _70 ? _116 : gnd;
    assign _113 = _59 ? gnd : vdd;
    assign _114 = _56 ? _113 : gnd;
    assign _111 = _42 == _276;
    assign _115 = _111 ? _114 : gnd;
    assign _110 = _42 == _286;
    assign _118 = _110 ? _117 : _115;
    assign _109 = _42 == _287;
    assign _121 = _109 ? _120 : _118;
    assign _122 = _36 ? gnd : _121;
    assign _5 = _122;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _125 <= _124;
        else
            _125 <= _5;
    end
    assign _178 = 16'b0000000000000000;
    assign _183 = _24 ? _179 : _132;
    assign _184 = _59 ? _183 : _179;
    assign _185 = _70 ? _184 : _179;
    assign _170 = _168 ? _178 : _132;
    assign _171 = _167 ? _170 : _132;
    assign _161 = _132[14:0];
    assign _162 = { _161,
                    _59 };
    assign _156 = _155[7:0];
    assign _158 = { _156,
                    _50 };
    assign _153 = 4'b0000;
    assign _152 = _151[11:0];
    assign _154 = { _152,
                    _153 };
    assign _149 = 2'b00;
    assign _148 = _147[13:0];
    assign _150 = { _148,
                    _149 };
    assign _144 = _143[14:0];
    assign _146 = { _144,
                    _124 };
    assign _142 = 15'b000000000000000;
    assign _143 = { _142,
                    _59 };
    assign _141 = _137[0:0];
    assign _147 = _141 ? _146 : _143;
    assign _140 = _137[1:1];
    assign _151 = _140 ? _150 : _147;
    assign _139 = _137[2:2];
    assign _155 = _139 ? _154 : _151;
    assign _138 = _137[3:3];
    assign _159 = _138 ? _158 : _155;
    assign _160 = _132 | _159;
    assign _8 = msb_first;
    assign _163 = _8 ? _162 : _160;
    assign _164 = _134 ? _163 : _132;
    assign _129 = _42 == _293;
    assign _165 = _129 ? _164 : _132;
    assign _127 = _42 == _297;
    assign _172 = _127 ? _171 : _165;
    assign _174 = _36 ? _178 : _172;
    assign _9 = _174;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _132 <= _178;
        else
            _132 <= _9;
    end
    assign _180 = _59 ? _132 : _179;
    assign _181 = _56 ? _180 : _179;
    assign _176 = _42 == _276;
    assign _182 = _176 ? _181 : _179;
    assign _175 = _42 == _286;
    assign _186 = _175 ? _185 : _182;
    assign _187 = _36 ? _179 : _186;
    assign _10 = _187;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _179 <= _178;
        else
            _179 <= _10;
    end
    assign _307 = _24 ? gnd : vdd;
    assign _308 = _59 ? _307 : gnd;
    assign _309 = _70 ? _308 : gnd;
    assign _304 = _59 ? vdd : gnd;
    assign _305 = _56 ? _304 : gnd;
    assign _303 = _42 == _276;
    assign _306 = _303 ? _305 : gnd;
    assign _40 = 3'b000;
    assign _297 = 3'b001;
    assign _298 = _253 ? _297 : _42;
    assign _293 = 3'b010;
    assign _294 = _168 ? _293 : _40;
    assign _295 = _167 ? _294 : _42;
    assign _287 = 3'b011;
    assign _286 = 3'b100;
    assign _13 = parity_en;
    assign _288 = _13 ? _287 : _286;
    assign _15 = word_bits_m1;
    assign _197 = _168 ? _153 : _137;
    assign _198 = _167 ? _197 : _137;
    assign _191 = 4'b0001;
    assign _192 = _137 + _191;
    assign _193 = _190 ? _137 : _192;
    assign _194 = _134 ? _193 : _137;
    assign _189 = _42 == _293;
    assign _195 = _189 ? _194 : _137;
    assign _188 = _42 == _297;
    assign _199 = _188 ? _198 : _195;
    assign _201 = _36 ? _153 : _199;
    assign _16 = _201;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _137 <= _153;
        else
            _137 <= _16;
    end
    assign _190 = _137 == _15;
    assign _289 = _190 ? _288 : _42;
    assign _290 = _134 ? _289 : _42;
    assign _18 = parity_odd;
    assign gnd = 1'b0;
    assign _207 = _168 ? gnd : _79;
    assign _208 = _167 ? _207 : _79;
    assign _204 = _79 ^ _59;
    assign _205 = _134 ? _204 : _79;
    assign _203 = _42 == _293;
    assign _206 = _203 ? _205 : _79;
    assign _202 = _42 == _297;
    assign _209 = _202 ? _208 : _206;
    assign _210 = _36 ? gnd : _209;
    assign _19 = _210;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _79 <= _124;
        else
            _79 <= _19;
    end
    assign _80 = _79 ^ _59;
    assign _81 = _80 == _18;
    assign _283 = _81 ? _286 : _40;
    assign _284 = _76 ? _283 : _42;
    assign _276 = 3'b101;
    assign _277 = _24 ? _276 : _40;
    assign _278 = _59 ? _277 : _40;
    assign _279 = _70 ? _278 : _42;
    assign _271 = _59 ? _40 : _40;
    assign _257 = 16'b0000000000000001;
    assign _255 = _22[15:1];
    assign _256 = { _124,
                    _255 };
    assign _258 = _256 - _257;
    assign _251 = 16'b0000000000000011;
    assign _252 = _251 < _22;
    assign _249 = ~ _59;
    assign _20 = _59;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _248 <= _124;
        else
            _248 <= _20;
    end
    assign _250 = _248 & _249;
    assign _253 = _250 & _252;
    assign _259 = _253 ? _258 : _54;
    assign _168 = ~ _59;
    assign _243 = _168 ? _228 : _54;
    assign _242 = _54 - _257;
    assign _167 = _54 == _178;
    assign _244 = _167 ? _243 : _242;
    assign _238 = _54 - _257;
    assign _134 = _54 == _178;
    assign _239 = _134 ? _228 : _238;
    assign _234 = _54 - _257;
    assign _76 = _54 == _178;
    assign _235 = _76 ? _228 : _234;
    assign _22 = bit_period;
    assign _228 = _22 - _257;
    assign _24 = stop_bits_2;
    assign _229 = _24 ? _228 : _54;
    assign vdd = 1'b1;
    assign _26 = rst_n;
    assign _28 = clk;
    assign _30 = signal_in;
    assign _31 = _30;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _213 <= _124;
        else
            _213 <= _31;
    end
    assign _32 = _213;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _59 <= _124;
        else
            _59 <= _32;
    end
    assign _230 = _59 ? _229 : _54;
    assign _226 = _54 - _257;
    assign _70 = _54 == _178;
    assign _231 = _70 ? _230 : _226;
    assign _222 = _54 - _257;
    assign _223 = _56 ? _54 : _222;
    assign _220 = _42 == _276;
    assign _224 = _220 ? _223 : _54;
    assign _219 = _42 == _286;
    assign _232 = _219 ? _231 : _224;
    assign _218 = _42 == _287;
    assign _236 = _218 ? _235 : _232;
    assign _217 = _42 == _293;
    assign _240 = _217 ? _239 : _236;
    assign _216 = _42 == _297;
    assign _245 = _216 ? _244 : _240;
    assign _215 = _42 == _40;
    assign _260 = _215 ? _259 : _245;
    assign _262 = _36 ? _178 : _260;
    assign _33 = _262;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _54 <= _178;
        else
            _54 <= _33;
    end
    assign _56 = _54 == _178;
    assign _272 = _56 ? _271 : _42;
    assign _268 = _42 == _276;
    assign _273 = _268 ? _272 : _42;
    assign _267 = _42 == _286;
    assign _280 = _267 ? _279 : _273;
    assign _266 = _42 == _287;
    assign _285 = _266 ? _284 : _280;
    assign _265 = _42 == _293;
    assign _291 = _265 ? _290 : _285;
    assign _264 = _42 == _297;
    assign _296 = _264 ? _295 : _291;
    assign _263 = _42 == _40;
    assign _299 = _263 ? _298 : _296;
    assign _301 = _36 ? _40 : _299;
    assign _34 = _301;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _42 <= _40;
        else
            _42 <= _34;
    end
    assign _302 = _42 == _286;
    assign _310 = _302 ? _309 : _306;
    assign _36 = clear;
    assign _311 = _36 ? gnd : _310;
    assign _37 = _311;
    always @(posedge _28 or negedge _26) begin
        if (_26 == 0)
            _314 <= _124;
        else
            _314 <= _37;
    end
    assign word_valid = _314;
    assign word_data = _179;
    assign frame_err = _125;
    assign frames_ok = _92;
    assign frames_err = _51;

endmodule
