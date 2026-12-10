module top_bcd_adder (bcd_cout,
    cin,
    a,
    b,
    bcd_sum,
    seg);
 output bcd_cout;
 input cin;
 input [3:0] a;
 input [3:0] b;
 output [3:0] bcd_sum;
 output [6:0] seg;

 wire _00_;
 wire _01_;
 wire _02_;
 wire _03_;
 wire _04_;
 wire _05_;
 wire _06_;
 wire _07_;
 wire _08_;
 wire _09_;
 wire _10_;
 wire _11_;
 wire _12_;
 wire _13_;
 wire _14_;
 wire _15_;
 wire _16_;
 wire _17_;
 wire _18_;
 wire _19_;
 wire _20_;
 wire _21_;
 wire _22_;
 wire _23_;
 wire _24_;
 wire _25_;
 wire _26_;
 wire _27_;
 wire _28_;
 wire _29_;
 wire _30_;

 sky130_fd_sc_hd__xnor2_1 _31_ (.A(a[0]),
    .B(b[0]),
    .Y(_00_));
 sky130_fd_sc_hd__xnor2_1 _32_ (.A(cin),
    .B(_00_),
    .Y(bcd_sum[0]));
 sky130_fd_sc_hd__maj3_1 _33_ (.A(a[0]),
    .B(b[0]),
    .C(cin),
    .X(_01_));
 sky130_fd_sc_hd__xnor2_1 _34_ (.A(a[1]),
    .B(b[1]),
    .Y(_02_));
 sky130_fd_sc_hd__xnor2_1 _35_ (.A(_01_),
    .B(_02_),
    .Y(_03_));
 sky130_fd_sc_hd__maj3_1 _36_ (.A(a[1]),
    .B(b[1]),
    .C(_01_),
    .X(_04_));
 sky130_fd_sc_hd__xor2_1 _37_ (.A(a[2]),
    .B(b[2]),
    .X(_05_));
 sky130_fd_sc_hd__xnor2_1 _38_ (.A(_04_),
    .B(_05_),
    .Y(_06_));
 sky130_fd_sc_hd__nand2b_1 _39_ (.A_N(_03_),
    .B(_06_),
    .Y(_07_));
 sky130_fd_sc_hd__maj3_1 _40_ (.A(a[2]),
    .B(b[2]),
    .C(_04_),
    .X(_08_));
 sky130_fd_sc_hd__or2_0 _41_ (.A(a[3]),
    .B(b[3]),
    .X(_09_));
 sky130_fd_sc_hd__nand2_1 _42_ (.A(a[3]),
    .B(b[3]),
    .Y(_10_));
 sky130_fd_sc_hd__nand2_1 _43_ (.A(_09_),
    .B(_10_),
    .Y(_11_));
 sky130_fd_sc_hd__xnor2_1 _44_ (.A(_08_),
    .B(_11_),
    .Y(_12_));
 sky130_fd_sc_hd__maj3_1 _45_ (.A(a[3]),
    .B(b[3]),
    .C(_08_),
    .X(_13_));
 sky130_fd_sc_hd__a21oi_1 _46_ (.A1(_07_),
    .A2(_12_),
    .B1(_13_),
    .Y(_14_));
 sky130_fd_sc_hd__clkinv_1 _47_ (.A(_14_),
    .Y(bcd_cout));
 sky130_fd_sc_hd__nor2_1 _48_ (.A(_03_),
    .B(_14_),
    .Y(_15_));
 sky130_fd_sc_hd__xnor2_1 _49_ (.A(_03_),
    .B(_14_),
    .Y(bcd_sum[1]));
 sky130_fd_sc_hd__clkinv_1 _50_ (.A(bcd_sum[1]),
    .Y(_16_));
 sky130_fd_sc_hd__xor2_1 _51_ (.A(_06_),
    .B(_15_),
    .X(_17_));
 sky130_fd_sc_hd__clkinv_1 _52_ (.A(_17_),
    .Y(bcd_sum[2]));
 sky130_fd_sc_hd__a21oi_1 _53_ (.A1(_07_),
    .A2(_09_),
    .B1(_12_),
    .Y(_18_));
 sky130_fd_sc_hd__a21oi_1 _54_ (.A1(_07_),
    .A2(_12_),
    .B1(_18_),
    .Y(bcd_sum[3]));
 sky130_fd_sc_hd__nor2_1 _55_ (.A(bcd_sum[0]),
    .B(bcd_sum[1]),
    .Y(_19_));
 sky130_fd_sc_hd__nor2b_1 _56_ (.A(bcd_sum[1]),
    .B_N(_06_),
    .Y(_20_));
 sky130_fd_sc_hd__a22oi_1 _57_ (.A1(bcd_sum[2]),
    .A2(_19_),
    .B1(_20_),
    .B2(bcd_sum[0]),
    .Y(_21_));
 sky130_fd_sc_hd__nand2b_1 _58_ (.A_N(_20_),
    .B(bcd_sum[3]),
    .Y(_22_));
 sky130_fd_sc_hd__o21ai_0 _59_ (.A1(bcd_sum[3]),
    .A2(_21_),
    .B1(_22_),
    .Y(seg[0]));
 sky130_fd_sc_hd__nand2_1 _60_ (.A(bcd_sum[0]),
    .B(bcd_sum[1]),
    .Y(_23_));
 sky130_fd_sc_hd__xnor2_1 _61_ (.A(bcd_sum[0]),
    .B(bcd_sum[1]),
    .Y(_24_));
 sky130_fd_sc_hd__nor2_1 _62_ (.A(_17_),
    .B(_24_),
    .Y(_25_));
 sky130_fd_sc_hd__o21ai_0 _63_ (.A1(_17_),
    .A2(_24_),
    .B1(_22_),
    .Y(seg[1]));
 sky130_fd_sc_hd__o31ai_1 _64_ (.A1(bcd_sum[0]),
    .A2(_16_),
    .A3(bcd_sum[2]),
    .B1(_22_),
    .Y(seg[2]));
 sky130_fd_sc_hd__a21oi_1 _65_ (.A1(bcd_sum[0]),
    .A2(_16_),
    .B1(bcd_sum[2]),
    .Y(_26_));
 sky130_fd_sc_hd__o31ai_1 _66_ (.A1(bcd_sum[3]),
    .A2(_25_),
    .A3(_26_),
    .B1(_22_),
    .Y(seg[3]));
 sky130_fd_sc_hd__nor2_1 _67_ (.A(_06_),
    .B(bcd_sum[1]),
    .Y(_27_));
 sky130_fd_sc_hd__nor2_1 _68_ (.A(bcd_sum[0]),
    .B(_27_),
    .Y(_28_));
 sky130_fd_sc_hd__nand2_1 _69_ (.A(_22_),
    .B(_28_),
    .Y(seg[4]));
 sky130_fd_sc_hd__a211o_1 _70_ (.A1(bcd_sum[2]),
    .A2(_23_),
    .B1(_19_),
    .C1(bcd_sum[3]),
    .X(_29_));
 sky130_fd_sc_hd__nand2_1 _71_ (.A(_22_),
    .B(_29_),
    .Y(seg[5]));
 sky130_fd_sc_hd__a31oi_1 _72_ (.A1(bcd_sum[0]),
    .A2(bcd_sum[1]),
    .A3(bcd_sum[2]),
    .B1(_20_),
    .Y(_30_));
 sky130_fd_sc_hd__o21ai_0 _73_ (.A1(bcd_sum[3]),
    .A2(_30_),
    .B1(_22_),
    .Y(seg[6]));
 sky130_fd_sc_hd__tapvpwrvgnd_1 TAP_TAPCELL_ROW_0_0 ();
 sky130_fd_sc_hd__tapvpwrvgnd_1 TAP_TAPCELL_ROW_2_1 ();
 sky130_fd_sc_hd__tapvpwrvgnd_1 TAP_TAPCELL_ROW_4_2 ();
 sky130_fd_sc_hd__tapvpwrvgnd_1 TAP_TAPCELL_ROW_6_3 ();
 sky130_fd_sc_hd__tapvpwrvgnd_1 TAP_TAPCELL_ROW_8_4 ();
 sky130_fd_sc_hd__fill_8 FILLER_0_0 ();
 sky130_fd_sc_hd__fill_2 FILLER_0_8 ();
 sky130_fd_sc_hd__fill_1 FILLER_0_10 ();
 sky130_fd_sc_hd__fill_8 FILLER_0_18 ();
 sky130_fd_sc_hd__fill_4 FILLER_0_26 ();
 sky130_fd_sc_hd__fill_8 FILLER_0_31 ();
 sky130_fd_sc_hd__fill_4 FILLER_0_39 ();
 sky130_fd_sc_hd__fill_8 FILLER_0_46 ();
 sky130_fd_sc_hd__fill_2 FILLER_0_54 ();
 sky130_fd_sc_hd__fill_8 FILLER_1_0 ();
 sky130_fd_sc_hd__fill_2 FILLER_1_8 ();
 sky130_fd_sc_hd__fill_8 FILLER_1_25 ();
 sky130_fd_sc_hd__fill_4 FILLER_1_33 ();
 sky130_fd_sc_hd__fill_2 FILLER_1_53 ();
 sky130_fd_sc_hd__fill_1 FILLER_1_55 ();
 sky130_fd_sc_hd__fill_8 FILLER_2_0 ();
 sky130_fd_sc_hd__fill_8 FILLER_2_8 ();
 sky130_fd_sc_hd__fill_8 FILLER_2_16 ();
 sky130_fd_sc_hd__fill_4 FILLER_2_24 ();
 sky130_fd_sc_hd__fill_2 FILLER_2_28 ();
 sky130_fd_sc_hd__fill_2 FILLER_2_31 ();
 sky130_fd_sc_hd__fill_4 FILLER_3_0 ();
 sky130_fd_sc_hd__fill_2 FILLER_3_4 ();
 sky130_fd_sc_hd__fill_8 FILLER_3_21 ();
 sky130_fd_sc_hd__fill_8 FILLER_3_29 ();
 sky130_fd_sc_hd__fill_1 FILLER_3_37 ();
 sky130_fd_sc_hd__fill_2 FILLER_3_54 ();
 sky130_fd_sc_hd__fill_8 FILLER_4_0 ();
 sky130_fd_sc_hd__fill_4 FILLER_4_8 ();
 sky130_fd_sc_hd__fill_1 FILLER_4_12 ();
 sky130_fd_sc_hd__fill_8 FILLER_4_20 ();
 sky130_fd_sc_hd__fill_2 FILLER_4_28 ();
 sky130_fd_sc_hd__fill_8 FILLER_4_31 ();
 sky130_fd_sc_hd__fill_2 FILLER_4_39 ();
 sky130_fd_sc_hd__fill_2 FILLER_4_54 ();
 sky130_fd_sc_hd__fill_4 FILLER_5_0 ();
 sky130_fd_sc_hd__fill_2 FILLER_5_4 ();
 sky130_fd_sc_hd__fill_8 FILLER_5_13 ();
 sky130_fd_sc_hd__fill_8 FILLER_5_21 ();
 sky130_fd_sc_hd__fill_1 FILLER_5_29 ();
 sky130_fd_sc_hd__fill_2 FILLER_5_37 ();
 sky130_fd_sc_hd__fill_1 FILLER_5_42 ();
 sky130_fd_sc_hd__fill_4 FILLER_6_0 ();
 sky130_fd_sc_hd__fill_2 FILLER_6_4 ();
 sky130_fd_sc_hd__fill_1 FILLER_6_21 ();
 sky130_fd_sc_hd__fill_8 FILLER_6_45 ();
 sky130_fd_sc_hd__fill_2 FILLER_6_53 ();
 sky130_fd_sc_hd__fill_1 FILLER_6_55 ();
 sky130_fd_sc_hd__fill_4 FILLER_7_0 ();
 sky130_fd_sc_hd__fill_2 FILLER_7_4 ();
 sky130_fd_sc_hd__fill_8 FILLER_7_38 ();
 sky130_fd_sc_hd__fill_8 FILLER_7_46 ();
 sky130_fd_sc_hd__fill_2 FILLER_7_54 ();
 sky130_fd_sc_hd__fill_8 FILLER_8_0 ();
 sky130_fd_sc_hd__fill_4 FILLER_8_8 ();
 sky130_fd_sc_hd__fill_1 FILLER_8_12 ();
 sky130_fd_sc_hd__fill_8 FILLER_8_18 ();
 sky130_fd_sc_hd__fill_4 FILLER_8_26 ();
 sky130_fd_sc_hd__fill_8 FILLER_8_31 ();
 sky130_fd_sc_hd__fill_8 FILLER_8_39 ();
 sky130_fd_sc_hd__fill_8 FILLER_8_47 ();
 sky130_fd_sc_hd__fill_1 FILLER_8_55 ();
endmodule
