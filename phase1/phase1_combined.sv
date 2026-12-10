// Phase I RTL: compile this file with tb_top_bcd_adder.sv.
// Do not compile it together with the separate RTL files: they define the same modules.
module top_bcd_adder (
    input logic [3:0] a, b,
    input logic cin,
    output logic [3:0] bcd_sum,
    output logic bcd_cout,
    output logic [6:0] seg
);
    logic [3:0] raw_sum, correction_value;
    logic raw_cout, correct_flag, correction_cout;

    adder_4bit raw_adder (.a(a), .b(b), .cin(cin), .sum(raw_sum), .cout(raw_cout));
    correction_logic correction_detector (.raw_sum(raw_sum), .raw_cout(raw_cout), .correct_flag(correct_flag));
    assign correction_value = correct_flag ? 4'd6 : 4'd0;
    adder_4bit correction_adder (.a(raw_sum), .b(correction_value), .cin(1'b0), .sum(bcd_sum), .cout(correction_cout));
    assign bcd_cout = raw_cout | correction_cout;
    decoder_7seg seven_segment_decoder (.bcd(bcd_sum), .seg(seg));
endmodule

module adder_4bit (input logic [3:0] a, b, input logic cin, output logic [3:0] sum, output logic cout);
    assign {cout, sum} = a + b + cin;
endmodule

module correction_logic (input logic [3:0] raw_sum, input logic raw_cout, output logic correct_flag);
    assign correct_flag = raw_cout | (raw_sum > 4'd9);
endmodule

module decoder_7seg (input logic [3:0] bcd, output logic [6:0] seg);
    always_comb begin
        case (bcd)
            4'b0000: seg = 7'b1000000;
            4'b0001: seg = 7'b1111001;
            4'b0010: seg = 7'b0100100;
            4'b0011: seg = 7'b0110000;
            4'b0100: seg = 7'b0011001;
            4'b0101: seg = 7'b0010010;
            4'b0110: seg = 7'b0000010;
            4'b0111: seg = 7'b1111000;
            4'b1000: seg = 7'b0000000;
            4'b1001: seg = 7'b0010000;
            default: seg = 7'b1111111;
        endcase
    end
endmodule
