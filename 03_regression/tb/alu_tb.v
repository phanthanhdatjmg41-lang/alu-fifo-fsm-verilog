`timescale 1ns/1ps

module alu_tb;
	
	reg [31:0] a, b;
	reg [2:0] op;
	wire [31:0] result;
	wire zero;
	
	integer pass_count, fail_count;
	integer seed, seed0, num_rand, i , log;
	integer op_cnt[0:7]; // mang dem
	
	reg [31:0] ra, rb;
	reg [2:0] rop;
	
	alu dut ( .a(a), .b(b), .op(op), .result(result), .zero(zero) );
	
	
	function [31:0] model;
		input [31:0] fa, fb;
		input [2:0] fop;
		
		begin
			case(fop)
				3'b000: model = fa + fb;
				3'b001: model = fa - fb;
				3'b010: model = fa & fb;
				3'b011: model = fa | fb;
				3'b100: model = fa ^ fb;
				default: model = 32'd0;
			endcase
		end
	endfunction 
	
	task check;
		input [31:0] ta, tb;
		input [2:0] top;
		input [31:0] exp_result; // ketqua mong doi
		input exp_zero; 
		
		begin 
			a=ta; b=tb; op= top;
			#10;
			op_cnt[top] = op_cnt[top] + 1;
			if (result === exp_result && zero === exp_zero) begin
				pass_count = pass_count + 1;
				$fdisplay( log, "Pass op=%b a=%h b=%h -> %h %b", op, a, b, result , zero); // ghi vao file
				
				end else begin
				
					fail_count = fail_count + 1;
					$display("FAIL: op=%b a=%h b=%h expected %h %b got %h %b", op, a, b, exp_result, exp_zero, result , zero);
					$fdisplay(log, "Fail op=%b a=%h b=%h expected %h %b got %h %b", op , a, b, exp_result, exp_zero, result, zero);
					
				end
				
		end
	endtask
	
	task check_rand;
		input [31:0] ta, tb;
		input [2:0] top;
		reg [31:0] e; // bien cuc bo trong task
		begin
			e = model( ta, tb, top); // hoi mo hinh ket qua dung
			check(ta, tb, top, e, (e==32'd0));
		end
	endtask
	
	task report;
		begin
			$display("----------------------------");
			$display("Alu seed=%0d random=%0d", seed0, num_rand); 
			$display("ALU checks per op: ADD=%0d, Sub=%0d, And=%0d, Or=%0d, Xor=%0d, unused=%0d",
					op_cnt[0], op_cnt[1],op_cnt[2],op_cnt[3],op_cnt[4],
					op_cnt[5]+op_cnt[6]+op_cnt[7]); //5+6+7 thanh unused
					
					$display("Alu total: %0d passed, %0d failed", pass_count, fail_count);
					$fdisplay(log, "total: %0d passed, %0d failed (seed=%0d)", pass_count, fail_count, seed0);
					
					if(fail_count == 0) $display("RESULT: PASS");
					else 						$display("RESULT: FAIL");
		end
	endtask
	
	initial begin
	
		pass_count =0; fail_count = 0;
		for(i = 0; i<8; i = i +1) op_cnt[i] = 0; //dat 8 bo dem ve 0
		
		if(!$value$plusargs("N=%d", num_rand)) num_rand = 500;
		
		if(!$value$plusargs("SEED=%d", seed)) seed = 1; // doc +SEED=..., khong co thi = 1 (khong de x)
		seed0 = seed;
		
		log = $fopen("logs/alu.log"); // mo file log
		
		$fdisplay(log, "ALU test, seed=%0d, random=%0d", seed0, num_rand);
		
		
		check(32'd5,        32'd3,        3'b000, 32'd8,        1'b0);   // 5+3=8
        check(32'hFFFFFFFF, 32'd1,        3'b000, 32'd0,        1'b1);   // tran so -> 0, zero=1
        check(32'd5,        32'd3,        3'b001, 32'd2,        1'b0);   // 5-3=2
        check(32'd5,        32'd5,        3'b001, 32'd0,        1'b1);   // bang nhau -> 0
        check(32'd0,        32'd1,        3'b001, 32'hFFFFFFFF, 1'b0);   // 0-1 quay vong
        check(32'hF0F0F0F0, 32'hFF00FF00, 3'b010, 32'hF000F000, 1'b0);   // AND
        check(32'hF0F0F0F0, 32'h0F0F0F0F, 3'b011, 32'hFFFFFFFF, 1'b0);   // OR
        check(32'hA5A5A5A5, 32'hA5A5A5A5, 3'b100, 32'd0,        1'b1);   // XOR giong nhau -> 0
        check(32'd7,        32'd9,        3'b111, 32'd0,        1'b1);   // op khong dung -> 0
        // 2 ca moi: result = 80000000, chi bit 31 la 1, zero van phai = 0
        check(32'h80000000, 32'd0,        3'b000, 32'h80000000, 1'b0);
        check(32'h80000000, 32'd0,        3'b011, 32'h80000000, 1'b0);
		  
		  
		  for(i=0; i<num_rand; i = i+1) begin
			ra = $random(seed); // a ngau nhien
			rb = $random(seed);
			rop = {$random(seed)} % 8;
			
			if(({$random(seed)} % 8) == 0) rb= ra;
			check_rand(ra, rb, rop);
		end 
		report;
		$fclose(log);
		$finish;
	end
endmodule 