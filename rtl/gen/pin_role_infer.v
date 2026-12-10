module pin_role_infer (
    ci_sample_edge,
    bit_period_cycles,
    mr_rd_idx,
    pins_in,
    ci_clk_pin,
    ci_ambig_edge,
    af_frames_err,
    af_frames_ok,
    ci_active_pins,
    ci_ambig_clk,
    ci_valid,
    rst_n,
    clk,
    eval_start,
    clear,
    done,
    valid,
    unknown,
    link_class,
    confidence,
    ambig_flags,
    pin_clk,
    pin_tx_mosi,
    pin_rx_miso,
    pin_sel,
    sel_active_high,
    n_data_pins,
    mr_rd_data
);

    input ci_sample_edge;
    input [15:0] bit_period_cycles;
    input [2:0] mr_rd_idx;
    input [7:0] pins_in;
    input [2:0] ci_clk_pin;
    input ci_ambig_edge;
    input [7:0] af_frames_err;
    input [7:0] af_frames_ok;
    input [7:0] ci_active_pins;
    input ci_ambig_clk;
    input ci_valid;
    input rst_n;
    input clk;
    input eval_start;
    input clear;
    output done;
    output valid;
    output unknown;
    output [1:0] link_class;
    output [3:0] confidence;
    output [7:0] ambig_flags;
    output [3:0] pin_clk;
    output [3:0] pin_tx_mosi;
    output [3:0] pin_rx_miso;
    output [3:0] pin_sel;
    output sel_active_high;
    output [2:0] n_data_pins;
    output [15:0] mr_rd_data;

    wire [15:0] _92;
    wire [7:0] _95;
    wire [15:0] _96;
    wire [15:0] _97;
    wire [15:0] _99;
    wire [15:0] _1;
    reg [15:0] _94;
    wire [15:0] _104;
    wire [15:0] _106;
    wire [15:0] _2;
    reg [15:0] _102;
    wire [3:0] _580;
    wire [6:0] _581;
    wire [7:0] _582;
    wire [15:0] _583;
    wire [15:0] _584;
    wire [15:0] _586;
    wire [15:0] _3;
    reg [15:0] _109;
    wire [7:0] _680;
    wire [11:0] _681;
    wire [15:0] _682;
    wire [15:0] _683;
    wire [15:0] _685;
    wire [15:0] _4;
    reg [15:0] _589;
    wire [1:0] _694;
    wire [1:0] _693;
    wire [3:0] _695;
    wire [3:0] _692;
    wire [7:0] _696;
    wire _6;
    wire _691;
    wire [8:0] _697;
    wire [9:0] _698;
    wire [13:0] _699;
    wire [15:0] _700;
    wire [15:0] _701;
    wire [15:0] _703;
    wire [15:0] _7;
    reg [15:0] _688;
    wire [15:0] _708;
    wire [15:0] _710;
    wire [15:0] _8;
    reg [15:0] _706;
    wire [15:0] _10;
    wire [15:0] _714;
    wire [15:0] _716;
    wire [15:0] _11;
    reg [15:0] _713;
    wire [11:0] _762;
    wire [13:0] _763;
    wire [14:0] _764;
    wire [15:0] _765;
    wire [15:0] _766;
    wire [15:0] _768;
    wire [15:0] _12;
    reg [15:0] _719;
    wire [2:0] _14;
    reg [15:0] _769;
    wire [2:0] _771;
    wire [2:0] _773;
    wire [2:0] _775;
    wire [2:0] _16;
    reg [2:0] _772;
    wire _777;
    wire _488;
    wire _489;
    wire _490;
    wire _491;
    wire _492;
    wire _493;
    wire _494;
    wire _495;
    wire _496;
    wire _779;
    wire _780;
    wire _18;
    reg _778;
    wire [3:0] _679;
    wire [3:0] _784;
    wire [3:0] _786;
    wire [3:0] _20;
    reg [3:0] _783;
    wire [2:0] _669;
    wire [2:0] _670;
    wire [2:0] _671;
    wire [2:0] _672;
    wire [2:0] _673;
    wire [2:0] _674;
    wire [2:0] _675;
    wire [3:0] _676;
    wire _663;
    wire _664;
    wire _665;
    wire _659;
    wire _660;
    wire _661;
    wire _655;
    wire _656;
    wire _657;
    wire _651;
    wire _652;
    wire _653;
    wire _647;
    wire _648;
    wire _649;
    wire _643;
    wire _644;
    wire _645;
    wire _642;
    wire _646;
    wire _650;
    wire _654;
    wire _658;
    wire _662;
    wire _666;
    wire [3:0] _677;
    wire [3:0] _790;
    wire [3:0] _792;
    wire [3:0] _22;
    reg [3:0] _789;
    wire [2:0] _638;
    wire [2:0] _636;
    wire [2:0] _634;
    wire [2:0] _632;
    wire [2:0] _630;
    wire [2:0] _628;
    wire [2:0] _626;
    wire [2:0] _625;
    wire _621;
    wire _622;
    wire [2:0] _627;
    wire _619;
    wire _620;
    wire [2:0] _629;
    wire _617;
    wire _618;
    wire [2:0] _631;
    wire _615;
    wire _616;
    wire [2:0] _633;
    wire _613;
    wire _614;
    wire [2:0] _635;
    wire _611;
    wire _612;
    wire [2:0] _637;
    wire _609;
    wire _610;
    wire [2:0] _639;
    wire [3:0] _640;
    wire _606;
    wire _604;
    wire _602;
    wire _600;
    wire _598;
    wire _596;
    wire _594;
    wire _593;
    wire _595;
    wire _597;
    wire _599;
    wire _601;
    wire _603;
    wire _605;
    wire _607;
    wire [3:0] _641;
    wire [3:0] _796;
    wire [3:0] _798;
    wire [3:0] _24;
    reg [3:0] _795;
    wire [3:0] _591;
    wire [3:0] _592;
    wire [3:0] _802;
    wire [3:0] _804;
    wire [3:0] _26;
    reg [3:0] _801;
    wire [7:0] _808;
    wire [7:0] _810;
    wire [7:0] _28;
    reg [7:0] _807;
    wire [3:0] _760;
    wire [3:0] _758;
    wire [3:0] _757;
    wire _747;
    wire _576;
    wire [3:0] _577;
    wire _572;
    wire [3:0] _573;
    wire _568;
    wire [3:0] _569;
    wire _564;
    wire [3:0] _565;
    wire _560;
    wire [3:0] _561;
    wire _556;
    wire [3:0] _557;
    wire _552;
    wire [3:0] _553;
    wire [3:0] _542;
    wire [7:0] _544;
    wire [5:0] _538;
    wire [7:0] _540;
    wire [7:0] _536;
    wire [7:0] _535;
    wire _534;
    wire [7:0] _537;
    wire _533;
    wire [7:0] _541;
    wire [2:0] _531;
    wire _532;
    wire [7:0] _545;
    wire [2:0] _519;
    wire _486;
    wire _487;
    wire [2:0] _520;
    wire _484;
    wire _485;
    wire [2:0] _521;
    wire _482;
    wire _483;
    wire [2:0] _522;
    wire _480;
    wire _481;
    wire [2:0] _523;
    wire _478;
    wire _479;
    wire [2:0] _524;
    wire _476;
    wire _477;
    wire [2:0] _525;
    wire _434;
    wire _475;
    wire [2:0] _526;
    wire [3:0] _527;
    wire [9:0] _467;
    wire [11:0] _469;
    wire _470;
    wire _471;
    wire [11:0] _464;
    wire _465;
    wire _466;
    wire _472;
    wire [11:0] _456;
    wire [11:0] _832;
    wire [11:0] _833;
    wire [11:0] _829;
    wire _830;
    wire _831;
    wire [11:0] _834;
    wire _827;
    wire _826;
    wire _828;
    wire [11:0] _835;
    wire [11:0] _837;
    wire [11:0] _30;
    reg [11:0] _457;
    wire [9:0] _458;
    wire [11:0] _460;
    wire _461;
    wire _462;
    wire [11:0] _846;
    wire _843;
    wire _844;
    wire [11:0] _847;
    wire _839;
    wire _840;
    wire [7:0] _821;
    wire [7:0] _822;
    wire _824;
    wire _825;
    wire _838;
    wire _841;
    wire [11:0] _848;
    wire [11:0] _850;
    wire [11:0] _31;
    reg [11:0] _451;
    wire _453;
    wire _454;
    wire _463;
    wire _473;
    wire [11:0] _445;
    wire [11:0] _856;
    wire _853;
    wire _854;
    wire [11:0] _857;
    wire _851;
    wire [11:0] _858;
    wire [11:0] _860;
    wire [11:0] _32;
    reg [11:0] _444;
    wire _446;
    wire _447;
    wire _438;
    wire _439;
    wire _436;
    wire _440;
    wire _435;
    wire _441;
    wire _448;
    wire _474;
    wire [9:0] _425;
    wire [11:0] _427;
    wire _428;
    wire _429;
    wire _423;
    wire _424;
    wire _430;
    wire [11:0] _873;
    wire _870;
    wire _871;
    wire [11:0] _874;
    wire _867;
    wire _866;
    wire _868;
    wire [11:0] _875;
    wire [11:0] _877;
    wire [11:0] _33;
    reg [11:0] _415;
    wire [9:0] _416;
    wire [11:0] _418;
    wire _419;
    wire _420;
    wire [11:0] _886;
    wire _883;
    wire _884;
    wire [11:0] _887;
    wire _879;
    wire _880;
    wire [7:0] _861;
    wire [7:0] _862;
    wire _864;
    wire _865;
    wire _878;
    wire _881;
    wire [11:0] _888;
    wire [11:0] _890;
    wire [11:0] _34;
    reg [11:0] _409;
    wire _411;
    wire _412;
    wire _421;
    wire _431;
    wire [11:0] _896;
    wire _893;
    wire _894;
    wire [11:0] _897;
    wire _891;
    wire [11:0] _898;
    wire [11:0] _900;
    wire [11:0] _35;
    reg [11:0] _402;
    wire _404;
    wire _405;
    wire _396;
    wire _397;
    wire _394;
    wire _398;
    wire _393;
    wire _399;
    wire _406;
    wire _432;
    wire [9:0] _384;
    wire [11:0] _386;
    wire _387;
    wire _388;
    wire _382;
    wire _383;
    wire _389;
    wire [11:0] _913;
    wire _910;
    wire _911;
    wire [11:0] _914;
    wire _907;
    wire _906;
    wire _908;
    wire [11:0] _915;
    wire [11:0] _917;
    wire [11:0] _36;
    reg [11:0] _374;
    wire [9:0] _375;
    wire [11:0] _377;
    wire _378;
    wire _379;
    wire [11:0] _926;
    wire _923;
    wire _924;
    wire [11:0] _927;
    wire _919;
    wire _920;
    wire [7:0] _901;
    wire [7:0] _902;
    wire _904;
    wire _905;
    wire _918;
    wire _921;
    wire [11:0] _928;
    wire [11:0] _930;
    wire [11:0] _37;
    reg [11:0] _368;
    wire _370;
    wire _371;
    wire _380;
    wire _390;
    wire [11:0] _936;
    wire _933;
    wire _934;
    wire [11:0] _937;
    wire _931;
    wire [11:0] _938;
    wire [11:0] _940;
    wire [11:0] _38;
    reg [11:0] _361;
    wire _363;
    wire _364;
    wire _355;
    wire _356;
    wire _353;
    wire _357;
    wire _352;
    wire _358;
    wire _365;
    wire _391;
    wire [9:0] _343;
    wire [11:0] _345;
    wire _346;
    wire _347;
    wire _341;
    wire _342;
    wire _348;
    wire [11:0] _953;
    wire _950;
    wire _951;
    wire [11:0] _954;
    wire _947;
    wire _946;
    wire _948;
    wire [11:0] _955;
    wire [11:0] _957;
    wire [11:0] _39;
    reg [11:0] _333;
    wire [9:0] _334;
    wire [11:0] _336;
    wire _337;
    wire _338;
    wire [11:0] _966;
    wire _963;
    wire _964;
    wire [11:0] _967;
    wire _959;
    wire _960;
    wire [7:0] _941;
    wire [7:0] _942;
    wire _944;
    wire _945;
    wire _958;
    wire _961;
    wire [11:0] _968;
    wire [11:0] _970;
    wire [11:0] _40;
    reg [11:0] _327;
    wire _329;
    wire _330;
    wire _339;
    wire _349;
    wire [11:0] _976;
    wire _973;
    wire _974;
    wire [11:0] _977;
    wire _971;
    wire [11:0] _978;
    wire [11:0] _980;
    wire [11:0] _41;
    reg [11:0] _320;
    wire _322;
    wire _323;
    wire _314;
    wire _315;
    wire _312;
    wire _316;
    wire _311;
    wire _317;
    wire _324;
    wire _350;
    wire [9:0] _302;
    wire [11:0] _304;
    wire _305;
    wire _306;
    wire _300;
    wire _301;
    wire _307;
    wire [11:0] _993;
    wire _990;
    wire _991;
    wire [11:0] _994;
    wire _987;
    wire _986;
    wire _988;
    wire [11:0] _995;
    wire [11:0] _997;
    wire [11:0] _42;
    reg [11:0] _292;
    wire [9:0] _293;
    wire [11:0] _295;
    wire _296;
    wire _297;
    wire [11:0] _1006;
    wire _1003;
    wire _1004;
    wire [11:0] _1007;
    wire _999;
    wire _1000;
    wire [7:0] _981;
    wire [7:0] _982;
    wire _984;
    wire _985;
    wire _998;
    wire _1001;
    wire [11:0] _1008;
    wire [11:0] _1010;
    wire [11:0] _43;
    reg [11:0] _286;
    wire _288;
    wire _289;
    wire _298;
    wire _308;
    wire [11:0] _1016;
    wire _1013;
    wire _1014;
    wire [11:0] _1017;
    wire _1011;
    wire [11:0] _1018;
    wire [11:0] _1020;
    wire [11:0] _44;
    reg [11:0] _279;
    wire _281;
    wire _282;
    wire _273;
    wire _274;
    wire _271;
    wire _275;
    wire _270;
    wire _276;
    wire _283;
    wire _309;
    wire [9:0] _261;
    wire [11:0] _263;
    wire _264;
    wire _265;
    wire _259;
    wire _260;
    wire _266;
    wire [11:0] _1033;
    wire _1030;
    wire _1031;
    wire [11:0] _1034;
    wire _1027;
    wire _1026;
    wire _1028;
    wire [11:0] _1035;
    wire [11:0] _1037;
    wire [11:0] _45;
    reg [11:0] _251;
    wire [9:0] _252;
    wire [11:0] _254;
    wire _255;
    wire _256;
    wire [11:0] _1046;
    wire _1043;
    wire _1044;
    wire [11:0] _1047;
    wire _1039;
    wire _1040;
    wire [7:0] _1021;
    wire [7:0] _1022;
    wire _1024;
    wire _1025;
    wire _1038;
    wire _1041;
    wire [11:0] _1048;
    wire [11:0] _1050;
    wire [11:0] _46;
    reg [11:0] _245;
    wire _247;
    wire _248;
    wire _257;
    wire _267;
    wire [11:0] _1056;
    wire _1053;
    wire _1054;
    wire [11:0] _1057;
    wire _1051;
    wire [11:0] _1058;
    wire [11:0] _1060;
    wire [11:0] _47;
    reg [11:0] _238;
    wire _240;
    wire _241;
    wire _232;
    wire _233;
    wire _230;
    wire _234;
    wire _229;
    wire _235;
    wire _242;
    wire _268;
    wire [9:0] _220;
    wire [11:0] _222;
    wire _223;
    wire _224;
    wire _218;
    wire _219;
    wire _225;
    wire [11:0] _1073;
    wire _1070;
    wire _1071;
    wire [11:0] _1074;
    wire _1067;
    wire _1066;
    wire _1068;
    wire [11:0] _1075;
    wire [11:0] _1077;
    wire [11:0] _48;
    reg [11:0] _210;
    wire [9:0] _211;
    wire [11:0] _213;
    wire _214;
    wire _215;
    wire [11:0] _1086;
    wire _1083;
    wire _1084;
    wire [11:0] _1087;
    wire _1079;
    wire _1080;
    wire [7:0] _1061;
    wire [7:0] _1062;
    wire _1064;
    wire _1065;
    wire _1078;
    wire _1081;
    wire [11:0] _1088;
    wire [11:0] _1090;
    wire [11:0] _49;
    reg [11:0] _204;
    wire _206;
    wire _207;
    wire _216;
    wire _226;
    wire [11:0] _1096;
    wire _1093;
    wire _1094;
    wire [11:0] _1097;
    wire _1091;
    wire [11:0] _1098;
    wire [11:0] _1100;
    wire [11:0] _50;
    reg [11:0] _197;
    wire _199;
    wire _200;
    wire _191;
    wire _192;
    wire _189;
    wire _193;
    wire _188;
    wire _194;
    wire _201;
    wire _227;
    wire [9:0] _180;
    wire [11:0] _182;
    wire _183;
    wire _184;
    wire _178;
    wire _179;
    wire _185;
    wire [11:0] _1113;
    wire _1110;
    wire _1111;
    wire [11:0] _1114;
    wire _1107;
    wire _1106;
    wire _1108;
    wire [11:0] _1115;
    wire [11:0] _1117;
    wire [11:0] _51;
    reg [11:0] _170;
    wire [9:0] _171;
    wire [11:0] _173;
    wire _174;
    wire _175;
    wire [11:0] _1126;
    wire _1123;
    wire _1124;
    wire [11:0] _1127;
    wire _1119;
    wire _1120;
    wire [7:0] _1101;
    wire [7:0] _1102;
    wire _1104;
    wire _1105;
    wire _819;
    wire _820;
    wire _1118;
    wire _1121;
    wire [11:0] _1128;
    wire [11:0] _1130;
    wire [11:0] _52;
    reg [11:0] _164;
    wire _166;
    wire _167;
    wire _176;
    wire _186;
    wire [11:0] _1139;
    wire _1136;
    wire _1137;
    wire [11:0] _1140;
    wire [7:0] _53;
    reg [7:0] _816;
    wire [7:0] _55;
    wire [7:0] _56;
    reg [7:0] _1133;
    wire [7:0] _57;
    reg [7:0] _813;
    wire [7:0] _817;
    wire _1134;
    wire [11:0] _1141;
    wire [11:0] _1143;
    wire [11:0] _58;
    reg [11:0] _157;
    wire _159;
    wire _160;
    wire _151;
    wire _152;
    wire _149;
    wire _153;
    wire _148;
    wire _154;
    wire _161;
    wire _187;
    wire _228;
    wire _269;
    wire _310;
    wire _351;
    wire _392;
    wire _433;
    wire _516;
    wire [3:0] _528;
    wire _529;
    wire [7:0] _546;
    wire [7:0] _547;
    wire [3:0] _509;
    wire [7:0] _511;
    wire [5:0] _505;
    wire [7:0] _507;
    wire _501;
    wire [7:0] _504;
    wire _500;
    wire [7:0] _508;
    wire [2:0] _60;
    wire _499;
    wire [7:0] _512;
    wire [7:0] _513;
    wire [7:0] _514;
    wire [7:0] _515;
    wire [7:0] _548;
    wire _549;
    wire [3:0] _550;
    wire [3:0] _554;
    wire [3:0] _558;
    wire [3:0] _562;
    wire [3:0] _566;
    wire [3:0] _570;
    wire [3:0] _574;
    wire [3:0] _578;
    wire [2:0] _579;
    wire _744;
    wire _745;
    wire _748;
    wire [6:0] _742;
    wire [7:0] _749;
    wire [4:0] _750;
    wire [7:0] _752;
    wire _62;
    wire [7:0] _737;
    wire [5:0] _738;
    wire [7:0] _740;
    wire [7:0] _735;
    wire [7:0] _741;
    wire [7:0] _753;
    wire _755;
    wire _756;
    wire [3:0] _759;
    wire [3:0] _761;
    wire [3:0] _1147;
    wire [3:0] _1149;
    wire [3:0] _63;
    reg [3:0] _1146;
    wire [1:0] _1153;
    wire [1:0] _1155;
    wire [1:0] _65;
    reg [1:0] _1152;
    wire [1:0] _730;
    wire [1:0] _728;
    wire [7:0] _68;
    wire _724;
    wire _725;
    wire [7:0] _70;
    wire _722;
    wire _720;
    wire _723;
    wire _726;
    wire [1:0] _729;
    wire _140;
    wire [3:0] _141;
    wire _136;
    wire [3:0] _137;
    wire _132;
    wire [3:0] _133;
    wire _128;
    wire [3:0] _129;
    wire _124;
    wire [3:0] _125;
    wire _120;
    wire [3:0] _121;
    wire _116;
    wire [3:0] _117;
    wire [7:0] _72;
    wire _113;
    wire [3:0] _114;
    wire [3:0] _118;
    wire [3:0] _122;
    wire [3:0] _126;
    wire [3:0] _130;
    wire [3:0] _134;
    wire [3:0] _138;
    wire [3:0] _142;
    wire _144;
    wire _145;
    wire _74;
    wire _110;
    wire _76;
    wire _111;
    wire _146;
    wire [1:0] _731;
    wire _733;
    wire _1159;
    wire _1160;
    wire _77;
    reg _1158;
    wire _1164;
    wire _1165;
    wire _79;
    reg _1163;
    wire _82;
    wire _84;
    wire vdd;
    wire gnd;
    wire _86;
    wire _1166;
    wire _88;
    wire _1167;
    wire _89;
    reg _1170;
    assign _92 = 16'b0000000000000000;
    assign _95 = 8'b00000000;
    assign _96 = { _70,
                   _95 };
    assign _97 = _86 ? _96 : _94;
    assign _99 = _88 ? _92 : _97;
    assign _1 = _99;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _94 <= _92;
        else
            _94 <= _1;
    end
    assign _104 = _86 ? _92 : _102;
    assign _106 = _88 ? _92 : _104;
    assign _2 = _106;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _102 <= _92;
        else
            _102 <= _2;
    end
    assign _580 = 4'b0000;
    assign _581 = { _579,
                    _580 };
    assign _582 = { _496,
                    _581 };
    assign _583 = { _72,
                    _582 };
    assign _584 = _86 ? _583 : _109;
    assign _586 = _88 ? _92 : _584;
    assign _3 = _586;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _109 <= _92;
        else
            _109 <= _3;
    end
    assign _680 = { _677,
                    _679 };
    assign _681 = { _641,
                    _680 };
    assign _682 = { _592,
                    _681 };
    assign _683 = _86 ? _682 : _589;
    assign _685 = _88 ? _92 : _683;
    assign _4 = _685;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _589 <= _92;
        else
            _589 <= _4;
    end
    assign _694 = { gnd,
                    _146 };
    assign _693 = 2'b00;
    assign _695 = { _693,
                    _694 };
    assign _692 = 4'b0111;
    assign _696 = { _692,
                    _695 };
    assign _6 = ci_sample_edge;
    assign _691 = _146 ? _6 : gnd;
    assign _697 = { _691,
                    _696 };
    assign _698 = { gnd,
                    _697 };
    assign _699 = { _580,
                    _698 };
    assign _700 = { _693,
                    _699 };
    assign _701 = _86 ? _700 : _688;
    assign _703 = _88 ? _92 : _701;
    assign _7 = _703;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _688 <= _92;
        else
            _688 <= _7;
    end
    assign _708 = _86 ? _92 : _706;
    assign _710 = _88 ? _92 : _708;
    assign _8 = _710;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _706 <= _92;
        else
            _706 <= _8;
    end
    assign _10 = bit_period_cycles;
    assign _714 = _86 ? _10 : _713;
    assign _716 = _88 ? _92 : _714;
    assign _11 = _716;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _713 <= _92;
        else
            _713 <= _11;
    end
    assign _762 = { _761,
                    _753 };
    assign _763 = { _731,
                    _762 };
    assign _764 = { _733,
                    _763 };
    assign _765 = { vdd,
                    _764 };
    assign _766 = _86 ? _765 : _719;
    assign _768 = _88 ? _92 : _766;
    assign _12 = _768;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _719 <= _92;
        else
            _719 <= _12;
    end
    assign _14 = mr_rd_idx;
    always @* begin
        case (_14)
        0:
            _769 <= _719;
        1:
            _769 <= _713;
        2:
            _769 <= _706;
        3:
            _769 <= _688;
        4:
            _769 <= _589;
        5:
            _769 <= _109;
        6:
            _769 <= _102;
        default:
            _769 <= _94;
        endcase
    end
    assign _771 = 3'b000;
    assign _773 = _86 ? _579 : _772;
    assign _775 = _88 ? _771 : _773;
    assign _16 = _775;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _772 <= _771;
        else
            _772 <= _16;
    end
    assign _777 = 1'b0;
    assign _488 = _187 ? _185 : gnd;
    assign _489 = _487 ? _225 : _488;
    assign _490 = _485 ? _266 : _489;
    assign _491 = _483 ? _307 : _490;
    assign _492 = _481 ? _348 : _491;
    assign _493 = _479 ? _389 : _492;
    assign _494 = _477 ? _430 : _493;
    assign _495 = _475 ? _472 : _494;
    assign _496 = _146 ? _495 : gnd;
    assign _779 = _86 ? _496 : _778;
    assign _780 = _88 ? gnd : _779;
    assign _18 = _780;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _778 <= _777;
        else
            _778 <= _18;
    end
    assign _679 = _146 ? _528 : _580;
    assign _784 = _86 ? _679 : _783;
    assign _786 = _88 ? _580 : _784;
    assign _20 = _786;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _783 <= _580;
        else
            _783 <= _20;
    end
    assign _669 = _642 ? _626 : _771;
    assign _670 = _645 ? _628 : _669;
    assign _671 = _649 ? _630 : _670;
    assign _672 = _653 ? _632 : _671;
    assign _673 = _657 ? _634 : _672;
    assign _674 = _661 ? _636 : _673;
    assign _675 = _665 ? _638 : _674;
    assign _676 = { vdd,
                    _675 };
    assign _663 = ~ _662;
    assign _664 = _605 & _663;
    assign _665 = _664 & _606;
    assign _659 = ~ _658;
    assign _660 = _603 & _659;
    assign _661 = _660 & _604;
    assign _655 = ~ _654;
    assign _656 = _601 & _655;
    assign _657 = _656 & _602;
    assign _651 = ~ _650;
    assign _652 = _599 & _651;
    assign _653 = _652 & _600;
    assign _647 = ~ _646;
    assign _648 = _597 & _647;
    assign _649 = _648 & _598;
    assign _643 = ~ _642;
    assign _644 = _595 & _643;
    assign _645 = _644 & _596;
    assign _642 = _593 & _594;
    assign _646 = _642 | _645;
    assign _650 = _646 | _649;
    assign _654 = _650 | _653;
    assign _658 = _654 | _657;
    assign _662 = _658 | _661;
    assign _666 = _662 | _665;
    assign _677 = _666 ? _676 : _580;
    assign _790 = _86 ? _677 : _789;
    assign _792 = _88 ? _580 : _790;
    assign _22 = _792;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _789 <= _580;
        else
            _789 <= _22;
    end
    assign _638 = 3'b111;
    assign _636 = 3'b110;
    assign _634 = 3'b101;
    assign _632 = 3'b100;
    assign _630 = 3'b011;
    assign _628 = 3'b010;
    assign _626 = 3'b001;
    assign _625 = _593 ? _771 : _771;
    assign _621 = ~ _593;
    assign _622 = _621 & _594;
    assign _627 = _622 ? _626 : _625;
    assign _619 = ~ _595;
    assign _620 = _619 & _596;
    assign _629 = _620 ? _628 : _627;
    assign _617 = ~ _597;
    assign _618 = _617 & _598;
    assign _631 = _618 ? _630 : _629;
    assign _615 = ~ _599;
    assign _616 = _615 & _600;
    assign _633 = _616 ? _632 : _631;
    assign _613 = ~ _601;
    assign _614 = _613 & _602;
    assign _635 = _614 ? _634 : _633;
    assign _611 = ~ _603;
    assign _612 = _611 & _604;
    assign _637 = _612 ? _636 : _635;
    assign _609 = ~ _605;
    assign _610 = _609 & _606;
    assign _639 = _610 ? _638 : _637;
    assign _640 = { vdd,
                    _639 };
    assign _606 = _548[7:7];
    assign _604 = _548[6:6];
    assign _602 = _548[5:5];
    assign _600 = _548[4:4];
    assign _598 = _548[3:3];
    assign _596 = _548[2:2];
    assign _594 = _548[1:1];
    assign _593 = _548[0:0];
    assign _595 = _593 | _594;
    assign _597 = _595 | _596;
    assign _599 = _597 | _598;
    assign _601 = _599 | _600;
    assign _603 = _601 | _602;
    assign _605 = _603 | _604;
    assign _607 = _605 | _606;
    assign _641 = _607 ? _640 : _580;
    assign _796 = _86 ? _641 : _795;
    assign _798 = _88 ? _580 : _796;
    assign _24 = _798;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _795 <= _580;
        else
            _795 <= _24;
    end
    assign _591 = { vdd,
                    _60 };
    assign _592 = _146 ? _591 : _580;
    assign _802 = _86 ? _592 : _801;
    assign _804 = _88 ? _580 : _802;
    assign _26 = _804;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _801 <= _580;
        else
            _801 <= _26;
    end
    assign _808 = _86 ? _753 : _807;
    assign _810 = _88 ? _95 : _808;
    assign _28 = _810;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _807 <= _95;
        else
            _807 <= _28;
    end
    assign _760 = 4'b0010;
    assign _758 = 4'b1001;
    assign _757 = 4'b1111;
    assign _747 = _628 < _579;
    assign _576 = _548[7:7];
    assign _577 = { _771,
                    _576 };
    assign _572 = _548[6:6];
    assign _573 = { _771,
                    _572 };
    assign _568 = _548[5:5];
    assign _569 = { _771,
                    _568 };
    assign _564 = _548[4:4];
    assign _565 = { _771,
                    _564 };
    assign _560 = _548[3:3];
    assign _561 = { _771,
                    _560 };
    assign _556 = _548[2:2];
    assign _557 = { _771,
                    _556 };
    assign _552 = _548[1:1];
    assign _553 = { _771,
                    _552 };
    assign _542 = _541[3:0];
    assign _544 = { _542,
                    _580 };
    assign _538 = _537[5:0];
    assign _540 = { _538,
                    _693 };
    assign _536 = 8'b00000010;
    assign _535 = 8'b00000001;
    assign _534 = _531[0:0];
    assign _537 = _534 ? _536 : _535;
    assign _533 = _531[1:1];
    assign _541 = _533 ? _540 : _537;
    assign _531 = _528[2:0];
    assign _532 = _531[2:2];
    assign _545 = _532 ? _544 : _541;
    assign _519 = _187 ? _771 : _771;
    assign _486 = ~ _187;
    assign _487 = _486 & _227;
    assign _520 = _487 ? _626 : _519;
    assign _484 = ~ _228;
    assign _485 = _484 & _268;
    assign _521 = _485 ? _628 : _520;
    assign _482 = ~ _269;
    assign _483 = _482 & _309;
    assign _522 = _483 ? _630 : _521;
    assign _480 = ~ _310;
    assign _481 = _480 & _350;
    assign _523 = _481 ? _632 : _522;
    assign _478 = ~ _351;
    assign _479 = _478 & _391;
    assign _524 = _479 ? _634 : _523;
    assign _476 = ~ _392;
    assign _477 = _476 & _432;
    assign _525 = _477 ? _636 : _524;
    assign _434 = ~ _433;
    assign _475 = _434 & _474;
    assign _526 = _475 ? _638 : _525;
    assign _527 = { vdd,
                    _526 };
    assign _467 = _451[9:0];
    assign _469 = { _467,
                    _693 };
    assign _470 = _457 < _469;
    assign _471 = ~ _470;
    assign _464 = 12'b000000000100;
    assign _465 = _457 < _464;
    assign _466 = ~ _465;
    assign _472 = _466 & _471;
    assign _456 = 12'b000000000000;
    assign _832 = 12'b000000000001;
    assign _833 = _457 + _832;
    assign _829 = 12'b111111111111;
    assign _830 = _457 == _829;
    assign _831 = ~ _830;
    assign _834 = _831 ? _833 : _457;
    assign _827 = _813[7:7];
    assign _826 = _820 & _825;
    assign _828 = _826 & _827;
    assign _835 = _828 ? _834 : _457;
    assign _837 = _88 ? _456 : _835;
    assign _30 = _837;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _457 <= _456;
        else
            _457 <= _30;
    end
    assign _458 = _457[9:0];
    assign _460 = { _458,
                    _693 };
    assign _461 = _451 < _460;
    assign _462 = ~ _461;
    assign _846 = _451 + _832;
    assign _843 = _451 == _829;
    assign _844 = ~ _843;
    assign _847 = _844 ? _846 : _451;
    assign _839 = _813[7:7];
    assign _840 = ~ _839;
    assign _821 = 8'b01111111;
    assign _822 = _817 & _821;
    assign _824 = _822 == _95;
    assign _825 = ~ _824;
    assign _838 = _820 & _825;
    assign _841 = _838 & _840;
    assign _848 = _841 ? _847 : _451;
    assign _850 = _88 ? _456 : _848;
    assign _31 = _850;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _451 <= _456;
        else
            _451 <= _31;
    end
    assign _453 = _451 < _464;
    assign _454 = ~ _453;
    assign _463 = _454 & _462;
    assign _473 = _463 | _472;
    assign _445 = 12'b000000000010;
    assign _856 = _444 + _832;
    assign _853 = _444 == _829;
    assign _854 = ~ _853;
    assign _857 = _854 ? _856 : _444;
    assign _851 = _817[7:7];
    assign _858 = _851 ? _857 : _444;
    assign _860 = _88 ? _456 : _858;
    assign _32 = _860;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _444 <= _456;
        else
            _444 <= _32;
    end
    assign _446 = _444 < _445;
    assign _447 = ~ _446;
    assign _438 = _638 == _60;
    assign _439 = ~ _438;
    assign _436 = ~ _76;
    assign _440 = _436 | _439;
    assign _435 = _72[7:7];
    assign _441 = _435 & _440;
    assign _448 = _441 & _447;
    assign _474 = _448 & _473;
    assign _425 = _409[9:0];
    assign _427 = { _425,
                    _693 };
    assign _428 = _415 < _427;
    assign _429 = ~ _428;
    assign _423 = _415 < _464;
    assign _424 = ~ _423;
    assign _430 = _424 & _429;
    assign _873 = _415 + _832;
    assign _870 = _415 == _829;
    assign _871 = ~ _870;
    assign _874 = _871 ? _873 : _415;
    assign _867 = _813[6:6];
    assign _866 = _820 & _865;
    assign _868 = _866 & _867;
    assign _875 = _868 ? _874 : _415;
    assign _877 = _88 ? _456 : _875;
    assign _33 = _877;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _415 <= _456;
        else
            _415 <= _33;
    end
    assign _416 = _415[9:0];
    assign _418 = { _416,
                    _693 };
    assign _419 = _409 < _418;
    assign _420 = ~ _419;
    assign _886 = _409 + _832;
    assign _883 = _409 == _829;
    assign _884 = ~ _883;
    assign _887 = _884 ? _886 : _409;
    assign _879 = _813[6:6];
    assign _880 = ~ _879;
    assign _861 = 8'b10111111;
    assign _862 = _817 & _861;
    assign _864 = _862 == _95;
    assign _865 = ~ _864;
    assign _878 = _820 & _865;
    assign _881 = _878 & _880;
    assign _888 = _881 ? _887 : _409;
    assign _890 = _88 ? _456 : _888;
    assign _34 = _890;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _409 <= _456;
        else
            _409 <= _34;
    end
    assign _411 = _409 < _464;
    assign _412 = ~ _411;
    assign _421 = _412 & _420;
    assign _431 = _421 | _430;
    assign _896 = _402 + _832;
    assign _893 = _402 == _829;
    assign _894 = ~ _893;
    assign _897 = _894 ? _896 : _402;
    assign _891 = _817[6:6];
    assign _898 = _891 ? _897 : _402;
    assign _900 = _88 ? _456 : _898;
    assign _35 = _900;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _402 <= _456;
        else
            _402 <= _35;
    end
    assign _404 = _402 < _445;
    assign _405 = ~ _404;
    assign _396 = _636 == _60;
    assign _397 = ~ _396;
    assign _394 = ~ _76;
    assign _398 = _394 | _397;
    assign _393 = _72[6:6];
    assign _399 = _393 & _398;
    assign _406 = _399 & _405;
    assign _432 = _406 & _431;
    assign _384 = _368[9:0];
    assign _386 = { _384,
                    _693 };
    assign _387 = _374 < _386;
    assign _388 = ~ _387;
    assign _382 = _374 < _464;
    assign _383 = ~ _382;
    assign _389 = _383 & _388;
    assign _913 = _374 + _832;
    assign _910 = _374 == _829;
    assign _911 = ~ _910;
    assign _914 = _911 ? _913 : _374;
    assign _907 = _813[5:5];
    assign _906 = _820 & _905;
    assign _908 = _906 & _907;
    assign _915 = _908 ? _914 : _374;
    assign _917 = _88 ? _456 : _915;
    assign _36 = _917;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _374 <= _456;
        else
            _374 <= _36;
    end
    assign _375 = _374[9:0];
    assign _377 = { _375,
                    _693 };
    assign _378 = _368 < _377;
    assign _379 = ~ _378;
    assign _926 = _368 + _832;
    assign _923 = _368 == _829;
    assign _924 = ~ _923;
    assign _927 = _924 ? _926 : _368;
    assign _919 = _813[5:5];
    assign _920 = ~ _919;
    assign _901 = 8'b11011111;
    assign _902 = _817 & _901;
    assign _904 = _902 == _95;
    assign _905 = ~ _904;
    assign _918 = _820 & _905;
    assign _921 = _918 & _920;
    assign _928 = _921 ? _927 : _368;
    assign _930 = _88 ? _456 : _928;
    assign _37 = _930;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _368 <= _456;
        else
            _368 <= _37;
    end
    assign _370 = _368 < _464;
    assign _371 = ~ _370;
    assign _380 = _371 & _379;
    assign _390 = _380 | _389;
    assign _936 = _361 + _832;
    assign _933 = _361 == _829;
    assign _934 = ~ _933;
    assign _937 = _934 ? _936 : _361;
    assign _931 = _817[5:5];
    assign _938 = _931 ? _937 : _361;
    assign _940 = _88 ? _456 : _938;
    assign _38 = _940;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _361 <= _456;
        else
            _361 <= _38;
    end
    assign _363 = _361 < _445;
    assign _364 = ~ _363;
    assign _355 = _634 == _60;
    assign _356 = ~ _355;
    assign _353 = ~ _76;
    assign _357 = _353 | _356;
    assign _352 = _72[5:5];
    assign _358 = _352 & _357;
    assign _365 = _358 & _364;
    assign _391 = _365 & _390;
    assign _343 = _327[9:0];
    assign _345 = { _343,
                    _693 };
    assign _346 = _333 < _345;
    assign _347 = ~ _346;
    assign _341 = _333 < _464;
    assign _342 = ~ _341;
    assign _348 = _342 & _347;
    assign _953 = _333 + _832;
    assign _950 = _333 == _829;
    assign _951 = ~ _950;
    assign _954 = _951 ? _953 : _333;
    assign _947 = _813[4:4];
    assign _946 = _820 & _945;
    assign _948 = _946 & _947;
    assign _955 = _948 ? _954 : _333;
    assign _957 = _88 ? _456 : _955;
    assign _39 = _957;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _333 <= _456;
        else
            _333 <= _39;
    end
    assign _334 = _333[9:0];
    assign _336 = { _334,
                    _693 };
    assign _337 = _327 < _336;
    assign _338 = ~ _337;
    assign _966 = _327 + _832;
    assign _963 = _327 == _829;
    assign _964 = ~ _963;
    assign _967 = _964 ? _966 : _327;
    assign _959 = _813[4:4];
    assign _960 = ~ _959;
    assign _941 = 8'b11101111;
    assign _942 = _817 & _941;
    assign _944 = _942 == _95;
    assign _945 = ~ _944;
    assign _958 = _820 & _945;
    assign _961 = _958 & _960;
    assign _968 = _961 ? _967 : _327;
    assign _970 = _88 ? _456 : _968;
    assign _40 = _970;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _327 <= _456;
        else
            _327 <= _40;
    end
    assign _329 = _327 < _464;
    assign _330 = ~ _329;
    assign _339 = _330 & _338;
    assign _349 = _339 | _348;
    assign _976 = _320 + _832;
    assign _973 = _320 == _829;
    assign _974 = ~ _973;
    assign _977 = _974 ? _976 : _320;
    assign _971 = _817[4:4];
    assign _978 = _971 ? _977 : _320;
    assign _980 = _88 ? _456 : _978;
    assign _41 = _980;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _320 <= _456;
        else
            _320 <= _41;
    end
    assign _322 = _320 < _445;
    assign _323 = ~ _322;
    assign _314 = _632 == _60;
    assign _315 = ~ _314;
    assign _312 = ~ _76;
    assign _316 = _312 | _315;
    assign _311 = _72[4:4];
    assign _317 = _311 & _316;
    assign _324 = _317 & _323;
    assign _350 = _324 & _349;
    assign _302 = _286[9:0];
    assign _304 = { _302,
                    _693 };
    assign _305 = _292 < _304;
    assign _306 = ~ _305;
    assign _300 = _292 < _464;
    assign _301 = ~ _300;
    assign _307 = _301 & _306;
    assign _993 = _292 + _832;
    assign _990 = _292 == _829;
    assign _991 = ~ _990;
    assign _994 = _991 ? _993 : _292;
    assign _987 = _813[3:3];
    assign _986 = _820 & _985;
    assign _988 = _986 & _987;
    assign _995 = _988 ? _994 : _292;
    assign _997 = _88 ? _456 : _995;
    assign _42 = _997;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _292 <= _456;
        else
            _292 <= _42;
    end
    assign _293 = _292[9:0];
    assign _295 = { _293,
                    _693 };
    assign _296 = _286 < _295;
    assign _297 = ~ _296;
    assign _1006 = _286 + _832;
    assign _1003 = _286 == _829;
    assign _1004 = ~ _1003;
    assign _1007 = _1004 ? _1006 : _286;
    assign _999 = _813[3:3];
    assign _1000 = ~ _999;
    assign _981 = 8'b11110111;
    assign _982 = _817 & _981;
    assign _984 = _982 == _95;
    assign _985 = ~ _984;
    assign _998 = _820 & _985;
    assign _1001 = _998 & _1000;
    assign _1008 = _1001 ? _1007 : _286;
    assign _1010 = _88 ? _456 : _1008;
    assign _43 = _1010;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _286 <= _456;
        else
            _286 <= _43;
    end
    assign _288 = _286 < _464;
    assign _289 = ~ _288;
    assign _298 = _289 & _297;
    assign _308 = _298 | _307;
    assign _1016 = _279 + _832;
    assign _1013 = _279 == _829;
    assign _1014 = ~ _1013;
    assign _1017 = _1014 ? _1016 : _279;
    assign _1011 = _817[3:3];
    assign _1018 = _1011 ? _1017 : _279;
    assign _1020 = _88 ? _456 : _1018;
    assign _44 = _1020;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _279 <= _456;
        else
            _279 <= _44;
    end
    assign _281 = _279 < _445;
    assign _282 = ~ _281;
    assign _273 = _630 == _60;
    assign _274 = ~ _273;
    assign _271 = ~ _76;
    assign _275 = _271 | _274;
    assign _270 = _72[3:3];
    assign _276 = _270 & _275;
    assign _283 = _276 & _282;
    assign _309 = _283 & _308;
    assign _261 = _245[9:0];
    assign _263 = { _261,
                    _693 };
    assign _264 = _251 < _263;
    assign _265 = ~ _264;
    assign _259 = _251 < _464;
    assign _260 = ~ _259;
    assign _266 = _260 & _265;
    assign _1033 = _251 + _832;
    assign _1030 = _251 == _829;
    assign _1031 = ~ _1030;
    assign _1034 = _1031 ? _1033 : _251;
    assign _1027 = _813[2:2];
    assign _1026 = _820 & _1025;
    assign _1028 = _1026 & _1027;
    assign _1035 = _1028 ? _1034 : _251;
    assign _1037 = _88 ? _456 : _1035;
    assign _45 = _1037;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _251 <= _456;
        else
            _251 <= _45;
    end
    assign _252 = _251[9:0];
    assign _254 = { _252,
                    _693 };
    assign _255 = _245 < _254;
    assign _256 = ~ _255;
    assign _1046 = _245 + _832;
    assign _1043 = _245 == _829;
    assign _1044 = ~ _1043;
    assign _1047 = _1044 ? _1046 : _245;
    assign _1039 = _813[2:2];
    assign _1040 = ~ _1039;
    assign _1021 = 8'b11111011;
    assign _1022 = _817 & _1021;
    assign _1024 = _1022 == _95;
    assign _1025 = ~ _1024;
    assign _1038 = _820 & _1025;
    assign _1041 = _1038 & _1040;
    assign _1048 = _1041 ? _1047 : _245;
    assign _1050 = _88 ? _456 : _1048;
    assign _46 = _1050;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _245 <= _456;
        else
            _245 <= _46;
    end
    assign _247 = _245 < _464;
    assign _248 = ~ _247;
    assign _257 = _248 & _256;
    assign _267 = _257 | _266;
    assign _1056 = _238 + _832;
    assign _1053 = _238 == _829;
    assign _1054 = ~ _1053;
    assign _1057 = _1054 ? _1056 : _238;
    assign _1051 = _817[2:2];
    assign _1058 = _1051 ? _1057 : _238;
    assign _1060 = _88 ? _456 : _1058;
    assign _47 = _1060;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _238 <= _456;
        else
            _238 <= _47;
    end
    assign _240 = _238 < _445;
    assign _241 = ~ _240;
    assign _232 = _628 == _60;
    assign _233 = ~ _232;
    assign _230 = ~ _76;
    assign _234 = _230 | _233;
    assign _229 = _72[2:2];
    assign _235 = _229 & _234;
    assign _242 = _235 & _241;
    assign _268 = _242 & _267;
    assign _220 = _204[9:0];
    assign _222 = { _220,
                    _693 };
    assign _223 = _210 < _222;
    assign _224 = ~ _223;
    assign _218 = _210 < _464;
    assign _219 = ~ _218;
    assign _225 = _219 & _224;
    assign _1073 = _210 + _832;
    assign _1070 = _210 == _829;
    assign _1071 = ~ _1070;
    assign _1074 = _1071 ? _1073 : _210;
    assign _1067 = _813[1:1];
    assign _1066 = _820 & _1065;
    assign _1068 = _1066 & _1067;
    assign _1075 = _1068 ? _1074 : _210;
    assign _1077 = _88 ? _456 : _1075;
    assign _48 = _1077;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _210 <= _456;
        else
            _210 <= _48;
    end
    assign _211 = _210[9:0];
    assign _213 = { _211,
                    _693 };
    assign _214 = _204 < _213;
    assign _215 = ~ _214;
    assign _1086 = _204 + _832;
    assign _1083 = _204 == _829;
    assign _1084 = ~ _1083;
    assign _1087 = _1084 ? _1086 : _204;
    assign _1079 = _813[1:1];
    assign _1080 = ~ _1079;
    assign _1061 = 8'b11111101;
    assign _1062 = _817 & _1061;
    assign _1064 = _1062 == _95;
    assign _1065 = ~ _1064;
    assign _1078 = _820 & _1065;
    assign _1081 = _1078 & _1080;
    assign _1088 = _1081 ? _1087 : _204;
    assign _1090 = _88 ? _456 : _1088;
    assign _49 = _1090;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _204 <= _456;
        else
            _204 <= _49;
    end
    assign _206 = _204 < _464;
    assign _207 = ~ _206;
    assign _216 = _207 & _215;
    assign _226 = _216 | _225;
    assign _1096 = _197 + _832;
    assign _1093 = _197 == _829;
    assign _1094 = ~ _1093;
    assign _1097 = _1094 ? _1096 : _197;
    assign _1091 = _817[1:1];
    assign _1098 = _1091 ? _1097 : _197;
    assign _1100 = _88 ? _456 : _1098;
    assign _50 = _1100;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _197 <= _456;
        else
            _197 <= _50;
    end
    assign _199 = _197 < _445;
    assign _200 = ~ _199;
    assign _191 = _626 == _60;
    assign _192 = ~ _191;
    assign _189 = ~ _76;
    assign _193 = _189 | _192;
    assign _188 = _72[1:1];
    assign _194 = _188 & _193;
    assign _201 = _194 & _200;
    assign _227 = _201 & _226;
    assign _180 = _164[9:0];
    assign _182 = { _180,
                    _693 };
    assign _183 = _170 < _182;
    assign _184 = ~ _183;
    assign _178 = _170 < _464;
    assign _179 = ~ _178;
    assign _185 = _179 & _184;
    assign _1113 = _170 + _832;
    assign _1110 = _170 == _829;
    assign _1111 = ~ _1110;
    assign _1114 = _1111 ? _1113 : _170;
    assign _1107 = _813[0:0];
    assign _1106 = _820 & _1105;
    assign _1108 = _1106 & _1107;
    assign _1115 = _1108 ? _1114 : _170;
    assign _1117 = _88 ? _456 : _1115;
    assign _51 = _1117;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _170 <= _456;
        else
            _170 <= _51;
    end
    assign _171 = _170[9:0];
    assign _173 = { _171,
                    _693 };
    assign _174 = _164 < _173;
    assign _175 = ~ _174;
    assign _1126 = _164 + _832;
    assign _1123 = _164 == _829;
    assign _1124 = ~ _1123;
    assign _1127 = _1124 ? _1126 : _164;
    assign _1119 = _813[0:0];
    assign _1120 = ~ _1119;
    assign _1101 = 8'b11111110;
    assign _1102 = _817 & _1101;
    assign _1104 = _1102 == _95;
    assign _1105 = ~ _1104;
    assign _819 = _817 == _95;
    assign _820 = ~ _819;
    assign _1118 = _820 & _1105;
    assign _1121 = _1118 & _1120;
    assign _1128 = _1121 ? _1127 : _164;
    assign _1130 = _88 ? _456 : _1128;
    assign _52 = _1130;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _164 <= _456;
        else
            _164 <= _52;
    end
    assign _166 = _164 < _464;
    assign _167 = ~ _166;
    assign _176 = _167 & _175;
    assign _186 = _176 | _185;
    assign _1139 = _157 + _832;
    assign _1136 = _157 == _829;
    assign _1137 = ~ _1136;
    assign _1140 = _1137 ? _1139 : _157;
    assign _53 = _813;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _816 <= _95;
        else
            _816 <= _53;
    end
    assign _55 = pins_in;
    assign _56 = _55;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _1133 <= _95;
        else
            _1133 <= _56;
    end
    assign _57 = _1133;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _813 <= _95;
        else
            _813 <= _57;
    end
    assign _817 = _813 ^ _816;
    assign _1134 = _817[0:0];
    assign _1141 = _1134 ? _1140 : _157;
    assign _1143 = _88 ? _456 : _1141;
    assign _58 = _1143;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _157 <= _456;
        else
            _157 <= _58;
    end
    assign _159 = _157 < _445;
    assign _160 = ~ _159;
    assign _151 = _771 == _60;
    assign _152 = ~ _151;
    assign _149 = ~ _76;
    assign _153 = _149 | _152;
    assign _148 = _72[0:0];
    assign _154 = _148 & _153;
    assign _161 = _154 & _160;
    assign _187 = _161 & _186;
    assign _228 = _187 | _227;
    assign _269 = _228 | _268;
    assign _310 = _269 | _309;
    assign _351 = _310 | _350;
    assign _392 = _351 | _391;
    assign _433 = _392 | _432;
    assign _516 = _433 | _474;
    assign _528 = _516 ? _527 : _580;
    assign _529 = _528[3:3];
    assign _546 = _529 ? _545 : _95;
    assign _547 = ~ _546;
    assign _509 = _508[3:0];
    assign _511 = { _509,
                    _580 };
    assign _505 = _504[5:0];
    assign _507 = { _505,
                    _693 };
    assign _501 = _60[0:0];
    assign _504 = _501 ? _536 : _535;
    assign _500 = _60[1:1];
    assign _508 = _500 ? _507 : _504;
    assign _60 = ci_clk_pin;
    assign _499 = _60[2:2];
    assign _512 = _499 ? _511 : _508;
    assign _513 = _146 ? _512 : _95;
    assign _514 = ~ _513;
    assign _515 = _72 & _514;
    assign _548 = _515 & _547;
    assign _549 = _548[0:0];
    assign _550 = { _771,
                    _549 };
    assign _554 = _550 + _553;
    assign _558 = _554 + _557;
    assign _562 = _558 + _561;
    assign _566 = _562 + _565;
    assign _570 = _566 + _569;
    assign _574 = _570 + _573;
    assign _578 = _574 + _577;
    assign _579 = _578[2:0];
    assign _744 = _626 < _579;
    assign _745 = _726 & _744;
    assign _748 = _745 | _747;
    assign _742 = 7'b0000000;
    assign _749 = { _742,
                    _748 };
    assign _750 = _749[4:0];
    assign _752 = { _750,
                    _771 };
    assign _62 = ci_ambig_edge;
    assign _737 = { _742,
                    _62 };
    assign _738 = _737[5:0];
    assign _740 = { _738,
                    _693 };
    assign _735 = { _742,
                    _74 };
    assign _741 = _735 | _740;
    assign _753 = _741 | _752;
    assign _755 = _753 == _95;
    assign _756 = ~ _755;
    assign _759 = _756 ? _758 : _757;
    assign _761 = _733 ? _760 : _759;
    assign _1147 = _86 ? _761 : _1146;
    assign _1149 = _88 ? _580 : _1147;
    assign _63 = _1149;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _1146 <= _580;
        else
            _1146 <= _63;
    end
    assign _1153 = _86 ? _731 : _1152;
    assign _1155 = _88 ? _693 : _1153;
    assign _65 = _1155;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _1152 <= _693;
        else
            _1152 <= _65;
    end
    assign _730 = 2'b10;
    assign _728 = 2'b01;
    assign _68 = af_frames_err;
    assign _724 = _70 < _68;
    assign _725 = ~ _724;
    assign _70 = af_frames_ok;
    assign _722 = _95 < _70;
    assign _720 = ~ _146;
    assign _723 = _720 & _722;
    assign _726 = _723 & _725;
    assign _729 = _726 ? _728 : _693;
    assign _140 = _72[7:7];
    assign _141 = { _771,
                    _140 };
    assign _136 = _72[6:6];
    assign _137 = { _771,
                    _136 };
    assign _132 = _72[5:5];
    assign _133 = { _771,
                    _132 };
    assign _128 = _72[4:4];
    assign _129 = { _771,
                    _128 };
    assign _124 = _72[3:3];
    assign _125 = { _771,
                    _124 };
    assign _120 = _72[2:2];
    assign _121 = { _771,
                    _120 };
    assign _116 = _72[1:1];
    assign _117 = { _771,
                    _116 };
    assign _72 = ci_active_pins;
    assign _113 = _72[0:0];
    assign _114 = { _771,
                    _113 };
    assign _118 = _114 + _117;
    assign _122 = _118 + _121;
    assign _126 = _122 + _125;
    assign _130 = _126 + _129;
    assign _134 = _130 + _133;
    assign _138 = _134 + _137;
    assign _142 = _138 + _141;
    assign _144 = _142 < _760;
    assign _145 = ~ _144;
    assign _74 = ci_ambig_clk;
    assign _110 = ~ _74;
    assign _76 = ci_valid;
    assign _111 = _76 & _110;
    assign _146 = _111 & _145;
    assign _731 = _146 ? _730 : _729;
    assign _733 = _731 == _693;
    assign _1159 = _86 ? _733 : _1158;
    assign _1160 = _88 ? vdd : _1159;
    assign _77 = _1160;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _1158 <= _777;
        else
            _1158 <= _77;
    end
    assign _1164 = _86 ? vdd : _1163;
    assign _1165 = _88 ? gnd : _1164;
    assign _79 = _1165;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _1163 <= _777;
        else
            _1163 <= _79;
    end
    assign _82 = rst_n;
    assign _84 = clk;
    assign vdd = 1'b1;
    assign gnd = 1'b0;
    assign _86 = eval_start;
    assign _1166 = _86 ? vdd : gnd;
    assign _88 = clear;
    assign _1167 = _88 ? gnd : _1166;
    assign _89 = _1167;
    always @(posedge _84 or negedge _82) begin
        if (_82 == 0)
            _1170 <= _777;
        else
            _1170 <= _89;
    end
    assign done = _1170;
    assign valid = _1163;
    assign unknown = _1158;
    assign link_class = _1152;
    assign confidence = _1146;
    assign ambig_flags = _807;
    assign pin_clk = _801;
    assign pin_tx_mosi = _795;
    assign pin_rx_miso = _789;
    assign pin_sel = _783;
    assign sel_active_high = _778;
    assign n_data_pins = _772;
    assign mr_rd_data = _769;

endmodule
