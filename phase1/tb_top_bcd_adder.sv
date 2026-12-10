module tb_top_bcd_adder;
    logic [3:0] a;
    logic [3:0] b;
    logic       cin;
    logic [3:0] bcd_sum;
    logic       bcd_cout;
    logic [6:0] seg;
    logic [3:0] invalid_bcd;
    logic [6:0] invalid_seg;
    integer     ai;
    integer     bi;
    integer     ci;
    integer     di;
    integer     expected;
    integer     errors;
    logic [6:0] expected_seg;

    top_bcd_adder dut (
        .a        (a),
        .b        (b),
        .cin      (cin),
        .bcd_sum  (bcd_sum),
        .bcd_cout (bcd_cout),
        .seg      (seg)
    );

    // Test the decoder's invalid-BCD protection independently.
    decoder_7seg invalid_input_decoder (
        .bcd (invalid_bcd),
        .seg (invalid_seg)
    );

    initial begin
        $dumpfile("bcd_adder_waveform.vcd");
        $dumpvars(0, tb_top_bcd_adder);
        errors = 0;

        // Test Case 1: 3 + 4 + 0 = 7
        a = 4'd3;
        b = 4'd4;
        cin = 1'b0;
        #1;
        if (bcd_sum !== 4'd7 || bcd_cout !== 1'b0 || seg !== 7'b1111000) begin
            $display("FAIL Test Case 1: 3 + 4 + 0");
            errors = errors + 1;
        end else
            $display("PASS Test Case 1: 3 + 4 + 0 = 7, seg = %b", seg);

        // Test Case 2: 5 + 5 + 0 = 10, requiring the +6 correction.
        a = 4'd5;
        b = 4'd5;
        cin = 1'b0;
        #1;
        if (bcd_sum !== 4'd0 || bcd_cout !== 1'b1 || seg !== 7'b1000000) begin
            $display("FAIL Test Case 2: 5 + 5 + 0");
            errors = errors + 1;
        end else
            $display("PASS Test Case 2: 5 + 5 + 0 = 10, seg = %b", seg);

        // Test Case 3: 9 + 9 + 1 = 19.
        a = 4'd9;
        b = 4'd9;
        cin = 1'b1;
        #1;
        if (bcd_sum !== 4'd9 || bcd_cout !== 1'b1 || seg !== 7'b0010000) begin
            $display("FAIL Test Case 3: 9 + 9 + 1");
            errors = errors + 1;
        end else
            $display("PASS Test Case 3: 9 + 9 + 1 = 19, seg = %b", seg);

        // Check every decoder input, including all invalid BCD encodings.
        for (di = 0; di <= 15; di = di + 1) begin
            invalid_bcd = di;
            case (di)
                0: expected_seg = 7'b1000000;
                1: expected_seg = 7'b1111001;
                2: expected_seg = 7'b0100100;
                3: expected_seg = 7'b0110000;
                4: expected_seg = 7'b0011001;
                5: expected_seg = 7'b0010010;
                6: expected_seg = 7'b0000010;
                7: expected_seg = 7'b1111000;
                8: expected_seg = 7'b0000000;
                9: expected_seg = 7'b0010000;
                default: expected_seg = 7'b1111111;
            endcase
            #1;
            if (invalid_seg !== expected_seg) begin
                $display("FAIL 7-segment decoder input %0d: expected %b, got %b",
                         di, expected_seg, invalid_seg);
                errors = errors + 1;
            end
        end

        for (ai = 0; ai <= 9; ai = ai + 1)
            for (bi = 0; bi <= 9; bi = bi + 1)
                for (ci = 0; ci <= 1; ci = ci + 1) begin
                    a = ai;
                    b = bi;
                    cin = ci;
                    #1;

                    expected = ai + bi + ci;
                    if (bcd_sum !== (expected % 10) ||
                        bcd_cout !== (expected / 10)) begin
                        $display("FAIL: %0d + %0d + %0d", ai, bi, ci);
                        errors = errors + 1;
                    end
                end

        if (errors == 0)
            $display("PASS: directed cases, all 16 decoder inputs, and 200 valid BCD combinations.");
        else
            $fatal(1, "%0d test(s) failed.", errors);

        $finish;
    end
endmodule
