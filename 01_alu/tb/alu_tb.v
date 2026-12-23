`timescale 1ns/1ps

module alu_tb;

    reg  [31:0] a;
    reg  [31:0] b;
    reg  [2:0]  op;
    wire [31:0] result;
    wire        zero;

    integer pass_count;
    integer fail_count;
	 
	     integer i;
    reg [31:0] ra;
    reg [31:0] rb;
    reg [2:0]  rop;
    reg [31:0] expected;

    alu dut (
        .a(a),
        .b(b),
        .op(op),
        .result(result),
        .zero(zero)
    );

    task check;
        input [31:0] ta;
        input [31:0] tb;
        input [2:0]  top;
        input [31:0] exp_result;
        input        exp_zero;
        begin
            a  = ta;
            b  = tb;
            op = top;
            #10;
            if (result === exp_result && zero === exp_zero) begin
                pass_count = pass_count + 1;
                $display("PASS: op=%b a=%h b=%h -> result=%h zero=%b", op, a, b, result, zero);
            end else begin
                fail_count = fail_count + 1;
                $display("FAIL: op=%b a=%h b=%h -> expected %h/%b, got %h/%b",
                         op, a, b, exp_result, exp_zero, result, zero);
            end
        end
    endtask

    initial begin
        pass_count = 0;
        fail_count = 0;

        check(32'd5,        32'd3,        3'b000, 32'd8,        1'b0);
        check(32'hFFFFFFFF, 32'd1,        3'b000, 32'd0,        1'b1);
        check(32'd5,        32'd3,        3'b001, 32'd2,        1'b0);
        check(32'd5,        32'd5,        3'b001, 32'd0,        1'b1);
        check(32'd0,        32'd1,        3'b001, 32'hFFFFFFFF, 1'b0);
        check(32'hF0F0F0F0, 32'hFF00FF00, 3'b010, 32'hF000F000, 1'b0);
        check(32'hF0F0F0F0, 32'h0F0F0F0F, 3'b011, 32'hFFFFFFFF, 1'b0);
        check(32'hA5A5A5A5, 32'hA5A5A5A5, 3'b100, 32'd0,        1'b1);
        check(32'd7,        32'd9,        3'b111, 32'd0,        1'b1);
			
			        for (i = 0; i < 200; i = i + 1) begin
            ra  = $random;
            rb  = $random;
            rop = $urandom_range(0, 4);
            case (rop)
                3'b000:  expected = ra + rb;
                3'b001:  expected = ra - rb;
                3'b010:  expected = ra & rb;
                3'b011:  expected = ra | rb;
                default: expected = ra ^ rb;
            endcase
            check(ra, rb, rop, expected, (expected == 32'd0));
        end
        $display("------------------------------");
        $display("TOTAL: %0d passed, %0d failed", pass_count, fail_count);
        if (fail_count == 0)
            $display("ALL TESTS PASSED");
        else
            $display("SOME TESTS FAILED");

        $finish;
    end

endmodule