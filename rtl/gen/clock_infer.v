module clock_infer (
    pins_in,
    rst_n,
    clk,
    eval_start,
    clear,
    done,
    valid,
    clk_pin,
    sample_edge,
    ambig_clk,
    ambig_edge,
    active_pins
);

    input [7:0] pins_in;
    input rst_n;
    input clk;
    input eval_start;
    input clear;
    output done;
    output valid;
    output [2:0] clk_pin;
    output sample_edge;
    output ambig_clk;
    output ambig_edge;
    output [7:0] active_pins;

    wire [7:0] _53;
    wire [11:0] _101;
    wire _102;
    wire _103;
    wire _96;
    wire _97;
    wire _90;
    wire _91;
    wire _84;
    wire _85;
    wire _78;
    wire _79;
    wire _72;
    wire _73;
    wire _66;
    wire _67;
    wire _60;
    wire _61;
    wire [7:0] _104;
    wire [7:0] _105;
    wire [7:0] _107;
    wire [7:0] _1;
    reg [7:0] _55;
    wire _109;
    wire _198;
    wire _199;
    wire _200;
    wire _202;
    wire _3;
    reg _110;
    wire [11:0] _206;
    wire _207;
    wire [11:0] _208;
    wire [11:0] _209;
    wire _210;
    wire [11:0] _211;
    wire [11:0] _212;
    wire _213;
    wire [11:0] _214;
    wire [11:0] _215;
    wire _216;
    wire [11:0] _217;
    wire [11:0] _218;
    wire _219;
    wire [11:0] _220;
    wire [11:0] _221;
    wire _222;
    wire [11:0] _223;
    wire [11:0] _224;
    wire _225;
    wire [11:0] _226;
    wire [11:0] _227;
    wire _228;
    wire [11:0] _229;
    wire [11:0] _230;
    wire [10:0] _231;
    wire [11:0] _233;
    wire _234;
    wire _235;
    wire _236;
    wire _237;
    wire _5;
    reg _205;
    wire [11:0] _259;
    wire [11:0] _260;
    wire [11:0] _256;
    wire _257;
    wire _258;
    wire [11:0] _261;
    wire _246;
    wire _255;
    wire [11:0] _262;
    wire [11:0] _264;
    wire [11:0] _7;
    reg [11:0] _171;
    wire [11:0] _276;
    wire _273;
    wire _274;
    wire [11:0] _277;
    wire _265;
    wire _271;
    wire [11:0] _278;
    wire [11:0] _280;
    wire [11:0] _8;
    reg [11:0] _168;
    wire [11:0] _292;
    wire _289;
    wire _290;
    wire [11:0] _293;
    wire _281;
    wire _287;
    wire [11:0] _294;
    wire [11:0] _296;
    wire [11:0] _9;
    reg [11:0] _165;
    wire [11:0] _308;
    wire _305;
    wire _306;
    wire [11:0] _309;
    wire _297;
    wire _303;
    wire [11:0] _310;
    wire [11:0] _312;
    wire [11:0] _10;
    reg [11:0] _162;
    wire [11:0] _324;
    wire _321;
    wire _322;
    wire [11:0] _325;
    wire _313;
    wire _319;
    wire [11:0] _326;
    wire [11:0] _328;
    wire [11:0] _11;
    reg [11:0] _159;
    wire [11:0] _340;
    wire _337;
    wire _338;
    wire [11:0] _341;
    wire _329;
    wire _335;
    wire [11:0] _342;
    wire [11:0] _344;
    wire [11:0] _12;
    reg [11:0] _156;
    wire [11:0] _356;
    wire _353;
    wire _354;
    wire [11:0] _357;
    wire _345;
    wire _351;
    wire [11:0] _358;
    wire [11:0] _360;
    wire [11:0] _13;
    reg [11:0] _153;
    wire [11:0] _372;
    wire _369;
    wire _370;
    wire [11:0] _373;
    wire _361;
    wire _367;
    wire [11:0] _374;
    wire [11:0] _376;
    wire [11:0] _14;
    reg [11:0] _150;
    reg [11:0] _172;
    wire [11:0] _383;
    wire _380;
    wire _381;
    wire [11:0] _384;
    wire [7:0] _250;
    wire [7:0] _251;
    wire _253;
    wire _254;
    wire _377;
    wire _378;
    wire [11:0] _385;
    wire [11:0] _387;
    wire [11:0] _15;
    reg [11:0] _196;
    wire [11:0] _394;
    wire _391;
    wire _392;
    wire [11:0] _395;
    wire [7:0] _266;
    wire [7:0] _267;
    wire _269;
    wire _270;
    wire _388;
    wire _389;
    wire [11:0] _396;
    wire [11:0] _398;
    wire [11:0] _16;
    reg [11:0] _193;
    wire [11:0] _405;
    wire _402;
    wire _403;
    wire [11:0] _406;
    wire [7:0] _282;
    wire [7:0] _283;
    wire _285;
    wire _286;
    wire _399;
    wire _400;
    wire [11:0] _407;
    wire [11:0] _409;
    wire [11:0] _17;
    reg [11:0] _190;
    wire [11:0] _416;
    wire _413;
    wire _414;
    wire [11:0] _417;
    wire [7:0] _298;
    wire [7:0] _299;
    wire _301;
    wire _302;
    wire _410;
    wire _411;
    wire [11:0] _418;
    wire [11:0] _420;
    wire [11:0] _18;
    reg [11:0] _187;
    wire [11:0] _427;
    wire _424;
    wire _425;
    wire [11:0] _428;
    wire [7:0] _314;
    wire [7:0] _315;
    wire _317;
    wire _318;
    wire _421;
    wire _422;
    wire [11:0] _429;
    wire [11:0] _431;
    wire [11:0] _19;
    reg [11:0] _184;
    wire [11:0] _438;
    wire _435;
    wire _436;
    wire [11:0] _439;
    wire [7:0] _330;
    wire [7:0] _331;
    wire _333;
    wire _334;
    wire _432;
    wire _433;
    wire [11:0] _440;
    wire [11:0] _442;
    wire [11:0] _20;
    reg [11:0] _181;
    wire [11:0] _449;
    wire _446;
    wire _447;
    wire [11:0] _450;
    wire [7:0] _346;
    wire [7:0] _347;
    wire _349;
    wire _350;
    wire _443;
    wire _444;
    wire [11:0] _451;
    wire [11:0] _453;
    wire [11:0] _21;
    reg [11:0] _178;
    wire [11:0] _460;
    wire _457;
    wire _458;
    wire [11:0] _461;
    wire [7:0] _362;
    wire [7:0] _363;
    wire _365;
    wire _366;
    wire _454;
    wire _455;
    wire [11:0] _462;
    wire [11:0] _464;
    wire [11:0] _22;
    reg [11:0] _175;
    reg [11:0] _197;
    wire _468;
    wire _469;
    wire _470;
    wire _471;
    wire _23;
    reg _467;
    wire [2:0] _473;
    wire [2:0] _146;
    wire [2:0] _144;
    wire [2:0] _142;
    wire [2:0] _140;
    wire [2:0] _138;
    wire [2:0] _136;
    wire [2:0] _134;
    wire [2:0] _133;
    wire [2:0] _135;
    wire [2:0] _137;
    wire [2:0] _139;
    wire [2:0] _141;
    wire [2:0] _143;
    wire [2:0] _145;
    wire [2:0] _147;
    wire [2:0] _475;
    wire [2:0] _476;
    wire [2:0] _478;
    wire [2:0] _25;
    reg [2:0] _474;
    wire [11:0] _128;
    wire [11:0] _484;
    wire _481;
    wire _482;
    wire [11:0] _485;
    wire _479;
    wire [11:0] _486;
    wire [11:0] _488;
    wire [11:0] _27;
    reg [11:0] _58;
    wire [11:0] _494;
    wire _491;
    wire _492;
    wire [11:0] _495;
    wire _489;
    wire [11:0] _496;
    wire [11:0] _498;
    wire [11:0] _28;
    reg [11:0] _64;
    wire [11:0] _504;
    wire _501;
    wire _502;
    wire [11:0] _505;
    wire _499;
    wire [11:0] _506;
    wire [11:0] _508;
    wire [11:0] _29;
    reg [11:0] _70;
    wire [11:0] _514;
    wire _511;
    wire _512;
    wire [11:0] _515;
    wire _509;
    wire [11:0] _516;
    wire [11:0] _518;
    wire [11:0] _30;
    reg [11:0] _76;
    wire [11:0] _524;
    wire _521;
    wire _522;
    wire [11:0] _525;
    wire _519;
    wire [11:0] _526;
    wire [11:0] _528;
    wire [11:0] _31;
    reg [11:0] _82;
    wire [11:0] _534;
    wire _531;
    wire _532;
    wire [11:0] _535;
    wire _529;
    wire [11:0] _536;
    wire [11:0] _538;
    wire [11:0] _32;
    reg [11:0] _88;
    wire [11:0] _544;
    wire _541;
    wire _542;
    wire [11:0] _545;
    wire _539;
    wire [11:0] _546;
    wire [11:0] _548;
    wire [11:0] _33;
    reg [11:0] _94;
    wire [11:0] _557;
    wire _554;
    wire _555;
    wire [11:0] _558;
    wire [7:0] _247;
    wire [7:0] _248;
    wire [7:0] _34;
    reg [7:0] _243;
    wire [7:0] _244;
    wire [7:0] _36;
    wire [7:0] _37;
    reg [7:0] _551;
    wire [7:0] _38;
    reg [7:0] _240;
    wire [7:0] _245;
    wire [7:0] _249;
    wire _552;
    wire [11:0] _559;
    wire [11:0] _561;
    wire [11:0] _39;
    reg [11:0] _100;
    wire _112;
    wire [11:0] _113;
    wire _114;
    wire [11:0] _115;
    wire _116;
    wire [11:0] _117;
    wire _118;
    wire [11:0] _119;
    wire _120;
    wire [11:0] _121;
    wire _122;
    wire [11:0] _123;
    wire _124;
    wire [11:0] _125;
    wire _126;
    wire [11:0] _127;
    wire _129;
    wire _130;
    wire _565;
    wire _566;
    wire _567;
    wire _40;
    reg _564;
    wire _43;
    wire _45;
    wire vdd;
    wire gnd;
    wire _47;
    wire _568;
    wire _49;
    wire _569;
    wire _50;
    reg _572;
    assign _53 = 8'b00000000;
    assign _101 = 12'b000000000010;
    assign _102 = _100 < _101;
    assign _103 = ~ _102;
    assign _96 = _94 < _101;
    assign _97 = ~ _96;
    assign _90 = _88 < _101;
    assign _91 = ~ _90;
    assign _84 = _82 < _101;
    assign _85 = ~ _84;
    assign _78 = _76 < _101;
    assign _79 = ~ _78;
    assign _72 = _70 < _101;
    assign _73 = ~ _72;
    assign _66 = _64 < _101;
    assign _67 = ~ _66;
    assign _60 = _58 < _101;
    assign _61 = ~ _60;
    assign _104 = { _61,
                    _67,
                    _73,
                    _79,
                    _85,
                    _91,
                    _97,
                    _103 };
    assign _105 = _47 ? _104 : _55;
    assign _107 = _49 ? _53 : _105;
    assign _1 = _107;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _55 <= _53;
        else
            _55 <= _1;
    end
    assign _109 = 1'b0;
    assign _198 = _172 == _197;
    assign _199 = _130 ? _198 : vdd;
    assign _200 = _47 ? _199 : _110;
    assign _202 = _49 ? gnd : _200;
    assign _3 = _202;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _110 <= _109;
        else
            _110 <= _3;
    end
    assign _206 = 12'b000000000000;
    assign _207 = _206 < _100;
    assign _208 = _207 ? _100 : _206;
    assign _209 = _112 ? _206 : _208;
    assign _210 = _209 < _94;
    assign _211 = _210 ? _94 : _209;
    assign _212 = _114 ? _113 : _211;
    assign _213 = _212 < _88;
    assign _214 = _213 ? _88 : _212;
    assign _215 = _116 ? _115 : _214;
    assign _216 = _215 < _82;
    assign _217 = _216 ? _82 : _215;
    assign _218 = _118 ? _117 : _217;
    assign _219 = _218 < _76;
    assign _220 = _219 ? _76 : _218;
    assign _221 = _120 ? _119 : _220;
    assign _222 = _221 < _70;
    assign _223 = _222 ? _70 : _221;
    assign _224 = _122 ? _121 : _223;
    assign _225 = _224 < _64;
    assign _226 = _225 ? _64 : _224;
    assign _227 = _124 ? _123 : _226;
    assign _228 = _227 < _58;
    assign _229 = _228 ? _58 : _227;
    assign _230 = _126 ? _125 : _229;
    assign _231 = _230[10:0];
    assign _233 = { _231,
                    _109 };
    assign _234 = _127 < _233;
    assign _235 = _130 ? _234 : vdd;
    assign _236 = _47 ? _235 : _205;
    assign _237 = _49 ? gnd : _236;
    assign _5 = _237;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _205 <= _109;
        else
            _205 <= _5;
    end
    assign _259 = 12'b000000000001;
    assign _260 = _171 + _259;
    assign _256 = 12'b111111111111;
    assign _257 = _171 == _256;
    assign _258 = ~ _257;
    assign _261 = _258 ? _260 : _171;
    assign _246 = _245[7:7];
    assign _255 = _246 & _254;
    assign _262 = _255 ? _261 : _171;
    assign _264 = _49 ? _206 : _262;
    assign _7 = _264;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _171 <= _206;
        else
            _171 <= _7;
    end
    assign _276 = _168 + _259;
    assign _273 = _168 == _256;
    assign _274 = ~ _273;
    assign _277 = _274 ? _276 : _168;
    assign _265 = _245[6:6];
    assign _271 = _265 & _270;
    assign _278 = _271 ? _277 : _168;
    assign _280 = _49 ? _206 : _278;
    assign _8 = _280;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _168 <= _206;
        else
            _168 <= _8;
    end
    assign _292 = _165 + _259;
    assign _289 = _165 == _256;
    assign _290 = ~ _289;
    assign _293 = _290 ? _292 : _165;
    assign _281 = _245[5:5];
    assign _287 = _281 & _286;
    assign _294 = _287 ? _293 : _165;
    assign _296 = _49 ? _206 : _294;
    assign _9 = _296;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _165 <= _206;
        else
            _165 <= _9;
    end
    assign _308 = _162 + _259;
    assign _305 = _162 == _256;
    assign _306 = ~ _305;
    assign _309 = _306 ? _308 : _162;
    assign _297 = _245[4:4];
    assign _303 = _297 & _302;
    assign _310 = _303 ? _309 : _162;
    assign _312 = _49 ? _206 : _310;
    assign _10 = _312;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _162 <= _206;
        else
            _162 <= _10;
    end
    assign _324 = _159 + _259;
    assign _321 = _159 == _256;
    assign _322 = ~ _321;
    assign _325 = _322 ? _324 : _159;
    assign _313 = _245[3:3];
    assign _319 = _313 & _318;
    assign _326 = _319 ? _325 : _159;
    assign _328 = _49 ? _206 : _326;
    assign _11 = _328;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _159 <= _206;
        else
            _159 <= _11;
    end
    assign _340 = _156 + _259;
    assign _337 = _156 == _256;
    assign _338 = ~ _337;
    assign _341 = _338 ? _340 : _156;
    assign _329 = _245[2:2];
    assign _335 = _329 & _334;
    assign _342 = _335 ? _341 : _156;
    assign _344 = _49 ? _206 : _342;
    assign _12 = _344;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _156 <= _206;
        else
            _156 <= _12;
    end
    assign _356 = _153 + _259;
    assign _353 = _153 == _256;
    assign _354 = ~ _353;
    assign _357 = _354 ? _356 : _153;
    assign _345 = _245[1:1];
    assign _351 = _345 & _350;
    assign _358 = _351 ? _357 : _153;
    assign _360 = _49 ? _206 : _358;
    assign _13 = _360;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _153 <= _206;
        else
            _153 <= _13;
    end
    assign _372 = _150 + _259;
    assign _369 = _150 == _256;
    assign _370 = ~ _369;
    assign _373 = _370 ? _372 : _150;
    assign _361 = _245[0:0];
    assign _367 = _361 & _366;
    assign _374 = _367 ? _373 : _150;
    assign _376 = _49 ? _206 : _374;
    assign _14 = _376;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _150 <= _206;
        else
            _150 <= _14;
    end
    always @* begin
        case (_147)
        0:
            _172 <= _150;
        1:
            _172 <= _153;
        2:
            _172 <= _156;
        3:
            _172 <= _159;
        4:
            _172 <= _162;
        5:
            _172 <= _165;
        6:
            _172 <= _168;
        default:
            _172 <= _171;
        endcase
    end
    assign _383 = _196 + _259;
    assign _380 = _196 == _256;
    assign _381 = ~ _380;
    assign _384 = _381 ? _383 : _196;
    assign _250 = 8'b01111111;
    assign _251 = _249 & _250;
    assign _253 = _251 == _53;
    assign _254 = ~ _253;
    assign _377 = _248[7:7];
    assign _378 = _377 & _254;
    assign _385 = _378 ? _384 : _196;
    assign _387 = _49 ? _206 : _385;
    assign _15 = _387;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _196 <= _206;
        else
            _196 <= _15;
    end
    assign _394 = _193 + _259;
    assign _391 = _193 == _256;
    assign _392 = ~ _391;
    assign _395 = _392 ? _394 : _193;
    assign _266 = 8'b10111111;
    assign _267 = _249 & _266;
    assign _269 = _267 == _53;
    assign _270 = ~ _269;
    assign _388 = _248[6:6];
    assign _389 = _388 & _270;
    assign _396 = _389 ? _395 : _193;
    assign _398 = _49 ? _206 : _396;
    assign _16 = _398;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _193 <= _206;
        else
            _193 <= _16;
    end
    assign _405 = _190 + _259;
    assign _402 = _190 == _256;
    assign _403 = ~ _402;
    assign _406 = _403 ? _405 : _190;
    assign _282 = 8'b11011111;
    assign _283 = _249 & _282;
    assign _285 = _283 == _53;
    assign _286 = ~ _285;
    assign _399 = _248[5:5];
    assign _400 = _399 & _286;
    assign _407 = _400 ? _406 : _190;
    assign _409 = _49 ? _206 : _407;
    assign _17 = _409;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _190 <= _206;
        else
            _190 <= _17;
    end
    assign _416 = _187 + _259;
    assign _413 = _187 == _256;
    assign _414 = ~ _413;
    assign _417 = _414 ? _416 : _187;
    assign _298 = 8'b11101111;
    assign _299 = _249 & _298;
    assign _301 = _299 == _53;
    assign _302 = ~ _301;
    assign _410 = _248[4:4];
    assign _411 = _410 & _302;
    assign _418 = _411 ? _417 : _187;
    assign _420 = _49 ? _206 : _418;
    assign _18 = _420;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _187 <= _206;
        else
            _187 <= _18;
    end
    assign _427 = _184 + _259;
    assign _424 = _184 == _256;
    assign _425 = ~ _424;
    assign _428 = _425 ? _427 : _184;
    assign _314 = 8'b11110111;
    assign _315 = _249 & _314;
    assign _317 = _315 == _53;
    assign _318 = ~ _317;
    assign _421 = _248[3:3];
    assign _422 = _421 & _318;
    assign _429 = _422 ? _428 : _184;
    assign _431 = _49 ? _206 : _429;
    assign _19 = _431;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _184 <= _206;
        else
            _184 <= _19;
    end
    assign _438 = _181 + _259;
    assign _435 = _181 == _256;
    assign _436 = ~ _435;
    assign _439 = _436 ? _438 : _181;
    assign _330 = 8'b11111011;
    assign _331 = _249 & _330;
    assign _333 = _331 == _53;
    assign _334 = ~ _333;
    assign _432 = _248[2:2];
    assign _433 = _432 & _334;
    assign _440 = _433 ? _439 : _181;
    assign _442 = _49 ? _206 : _440;
    assign _20 = _442;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _181 <= _206;
        else
            _181 <= _20;
    end
    assign _449 = _178 + _259;
    assign _446 = _178 == _256;
    assign _447 = ~ _446;
    assign _450 = _447 ? _449 : _178;
    assign _346 = 8'b11111101;
    assign _347 = _249 & _346;
    assign _349 = _347 == _53;
    assign _350 = ~ _349;
    assign _443 = _248[1:1];
    assign _444 = _443 & _350;
    assign _451 = _444 ? _450 : _178;
    assign _453 = _49 ? _206 : _451;
    assign _21 = _453;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _178 <= _206;
        else
            _178 <= _21;
    end
    assign _460 = _175 + _259;
    assign _457 = _175 == _256;
    assign _458 = ~ _457;
    assign _461 = _458 ? _460 : _175;
    assign _362 = 8'b11111110;
    assign _363 = _249 & _362;
    assign _365 = _363 == _53;
    assign _366 = ~ _365;
    assign _454 = _248[0:0];
    assign _455 = _454 & _366;
    assign _462 = _455 ? _461 : _175;
    assign _464 = _49 ? _206 : _462;
    assign _22 = _464;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _175 <= _206;
        else
            _175 <= _22;
    end
    always @* begin
        case (_147)
        0:
            _197 <= _175;
        1:
            _197 <= _178;
        2:
            _197 <= _181;
        3:
            _197 <= _184;
        4:
            _197 <= _187;
        5:
            _197 <= _190;
        6:
            _197 <= _193;
        default:
            _197 <= _196;
        endcase
    end
    assign _468 = _197 < _172;
    assign _469 = _130 ? _468 : _467;
    assign _470 = _47 ? _469 : _467;
    assign _471 = _49 ? gnd : _470;
    assign _23 = _471;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _467 <= _109;
        else
            _467 <= _23;
    end
    assign _473 = 3'b000;
    assign _146 = 3'b111;
    assign _144 = 3'b110;
    assign _142 = 3'b101;
    assign _140 = 3'b100;
    assign _138 = 3'b011;
    assign _136 = 3'b010;
    assign _134 = 3'b001;
    assign _133 = _112 ? _473 : _473;
    assign _135 = _114 ? _134 : _133;
    assign _137 = _116 ? _136 : _135;
    assign _139 = _118 ? _138 : _137;
    assign _141 = _120 ? _140 : _139;
    assign _143 = _122 ? _142 : _141;
    assign _145 = _124 ? _144 : _143;
    assign _147 = _126 ? _146 : _145;
    assign _475 = _130 ? _147 : _474;
    assign _476 = _47 ? _475 : _474;
    assign _478 = _49 ? _473 : _476;
    assign _25 = _478;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _474 <= _473;
        else
            _474 <= _25;
    end
    assign _128 = 12'b000000000100;
    assign _484 = _58 + _259;
    assign _481 = _58 == _256;
    assign _482 = ~ _481;
    assign _485 = _482 ? _484 : _58;
    assign _479 = _249[7:7];
    assign _486 = _479 ? _485 : _58;
    assign _488 = _49 ? _206 : _486;
    assign _27 = _488;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _58 <= _206;
        else
            _58 <= _27;
    end
    assign _494 = _64 + _259;
    assign _491 = _64 == _256;
    assign _492 = ~ _491;
    assign _495 = _492 ? _494 : _64;
    assign _489 = _249[6:6];
    assign _496 = _489 ? _495 : _64;
    assign _498 = _49 ? _206 : _496;
    assign _28 = _498;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _64 <= _206;
        else
            _64 <= _28;
    end
    assign _504 = _70 + _259;
    assign _501 = _70 == _256;
    assign _502 = ~ _501;
    assign _505 = _502 ? _504 : _70;
    assign _499 = _249[5:5];
    assign _506 = _499 ? _505 : _70;
    assign _508 = _49 ? _206 : _506;
    assign _29 = _508;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _70 <= _206;
        else
            _70 <= _29;
    end
    assign _514 = _76 + _259;
    assign _511 = _76 == _256;
    assign _512 = ~ _511;
    assign _515 = _512 ? _514 : _76;
    assign _509 = _249[4:4];
    assign _516 = _509 ? _515 : _76;
    assign _518 = _49 ? _206 : _516;
    assign _30 = _518;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _76 <= _206;
        else
            _76 <= _30;
    end
    assign _524 = _82 + _259;
    assign _521 = _82 == _256;
    assign _522 = ~ _521;
    assign _525 = _522 ? _524 : _82;
    assign _519 = _249[3:3];
    assign _526 = _519 ? _525 : _82;
    assign _528 = _49 ? _206 : _526;
    assign _31 = _528;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _82 <= _206;
        else
            _82 <= _31;
    end
    assign _534 = _88 + _259;
    assign _531 = _88 == _256;
    assign _532 = ~ _531;
    assign _535 = _532 ? _534 : _88;
    assign _529 = _249[2:2];
    assign _536 = _529 ? _535 : _88;
    assign _538 = _49 ? _206 : _536;
    assign _32 = _538;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _88 <= _206;
        else
            _88 <= _32;
    end
    assign _544 = _94 + _259;
    assign _541 = _94 == _256;
    assign _542 = ~ _541;
    assign _545 = _542 ? _544 : _94;
    assign _539 = _249[1:1];
    assign _546 = _539 ? _545 : _94;
    assign _548 = _49 ? _206 : _546;
    assign _33 = _548;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _94 <= _206;
        else
            _94 <= _33;
    end
    assign _557 = _100 + _259;
    assign _554 = _100 == _256;
    assign _555 = ~ _554;
    assign _558 = _555 ? _557 : _100;
    assign _247 = ~ _240;
    assign _248 = _247 & _243;
    assign _34 = _240;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _243 <= _53;
        else
            _243 <= _34;
    end
    assign _244 = ~ _243;
    assign _36 = pins_in;
    assign _37 = _36;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _551 <= _53;
        else
            _551 <= _37;
    end
    assign _38 = _551;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _240 <= _53;
        else
            _240 <= _38;
    end
    assign _245 = _240 & _244;
    assign _249 = _245 | _248;
    assign _552 = _249[0:0];
    assign _559 = _552 ? _558 : _100;
    assign _561 = _49 ? _206 : _559;
    assign _39 = _561;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _100 <= _206;
        else
            _100 <= _39;
    end
    assign _112 = _206 < _100;
    assign _113 = _112 ? _100 : _206;
    assign _114 = _113 < _94;
    assign _115 = _114 ? _94 : _113;
    assign _116 = _115 < _88;
    assign _117 = _116 ? _88 : _115;
    assign _118 = _117 < _82;
    assign _119 = _118 ? _82 : _117;
    assign _120 = _119 < _76;
    assign _121 = _120 ? _76 : _119;
    assign _122 = _121 < _70;
    assign _123 = _122 ? _70 : _121;
    assign _124 = _123 < _64;
    assign _125 = _124 ? _64 : _123;
    assign _126 = _125 < _58;
    assign _127 = _126 ? _58 : _125;
    assign _129 = _127 < _128;
    assign _130 = ~ _129;
    assign _565 = _130 ? vdd : gnd;
    assign _566 = _47 ? _565 : _564;
    assign _567 = _49 ? gnd : _566;
    assign _40 = _567;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _564 <= _109;
        else
            _564 <= _40;
    end
    assign _43 = rst_n;
    assign _45 = clk;
    assign vdd = 1'b1;
    assign gnd = 1'b0;
    assign _47 = eval_start;
    assign _568 = _47 ? vdd : gnd;
    assign _49 = clear;
    assign _569 = _49 ? gnd : _568;
    assign _50 = _569;
    always @(posedge _45 or negedge _43) begin
        if (_43 == 0)
            _572 <= _109;
        else
            _572 <= _50;
    end
    assign done = _572;
    assign valid = _564;
    assign clk_pin = _474;
    assign sample_edge = _467;
    assign ambig_clk = _205;
    assign ambig_edge = _110;
    assign active_pins = _55;

endmodule
