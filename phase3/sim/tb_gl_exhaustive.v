// Self-contained exhaustive check of the POST-ROUTE netlist (sim/top_bcd_adder_gl.v).
// Needs no Phase I files: the reference model is written here.
// Valid BCD inputs: A,B in 0..9, Cin in {0,1}  -> 200 vectors.
// seg encoding = decoder_7seg.sv (active-low, {g,f,e,d,c,b,a}).
`timescale 1ns/1ps
module tb_gl_exhaustive;
  reg  [3:0] a, b;
  reg        cin;
  wire [3:0] bcd_sum;
  wire       bcd_cout;
  wire [6:0] seg;
  top_bcd_adder dut (.a(a), .b(b), .cin(cin), .bcd_sum(bcd_sum), .bcd_cout(bcd_cout), .seg(seg));

  reg [6:0] segref [0:9];
  integer i, j, k, t, errors, n;
  initial begin
    segref[0]=7'b1000000; segref[1]=7'b1111001; segref[2]=7'b0100100; segref[3]=7'b0110000;
    segref[4]=7'b0011001; segref[5]=7'b0010010; segref[6]=7'b0000010; segref[7]=7'b1111000;
    segref[8]=7'b0000000; segref[9]=7'b0010000;
    errors = 0; n = 0;
    for (i = 0; i < 10; i = i + 1)
      for (j = 0; j < 10; j = j + 1)
        for (k = 0; k < 2; k = k + 1) begin
          a = i; b = j; cin = k; #1;
          t = i + j + k; n = n + 1;
          if (bcd_sum !== (t % 10) || bcd_cout !== (t >= 10) || seg !== segref[t % 10]) begin
            errors = errors + 1;
            $display("FAIL %0d+%0d+%0d: sum=%0d cout=%b seg=%b", i, j, k, bcd_sum, bcd_cout, seg);
          end
        end
    if (errors == 0) $display("PASS: post-route netlist, %0d/%0d BCD vectors correct (sum, carry, 7-seg)", n, n);
    else             $display("FAIL: %0d errors in %0d vectors", errors, n);
    $finish;
  end
endmodule
