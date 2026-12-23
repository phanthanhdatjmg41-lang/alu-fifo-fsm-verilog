`timescale 1ns/1ps

module seq_det_tb;

	reg clk, rst_n, in;
	wire det_mealy, det_moore;
	
	seq_det_mealy u_mealy ( .clk(clk), .rst_n(rst_n), .in(in), .detect(det_mealy) );
	seq_det_moore u_moore ( .clk(clk), .rst_n(rst_n), .in(in), .detect(det_moore) );
	
	initial clk = 0;
	always #5 clk = ~clk;
	
	reg [3:0] hist;
	integer pass_count, fail_count, i;
	
	task send;
	
		input b;
		begin
			@(negedge clk);
			in = b;
			#1;
			if (det_mealy === ({hist[2:0],b} == 4'b1011)) pass_count = pass_count + 1; //. Mealy có đầu ra phụ thuộc cả in, nên nó đã biết kết quả ngay khi in vừa đổi, trước cạnh lên. Mong đợi: ghép 3 bit gần nhất (hist[2:0]) với bit mới (b), nếu bằng 1011 thì detect phải bằng 1
			else begin 
				fail_count = fail_count + 1;
				$display("FAIL @%0t mealy in=%b hist=%b detect=%b", $time , b, hist, det_mealy);
			end
			
			@(posedge clk);
			hist={hist[2:0],b};
			#1;
			if ( det_moore === (hist == 4'b1011)) pass_count = pass_count +1; //Kiểm Moore lúc này. Moore chỉ nhìn trạng thái, nên đầu ra chỉ đổi sau khi trạng thái cập nhật. Mong đợi: hist (đã cập nhật) bằng 1011 thì detect bằng 1.
			else begin 
				fail_count = fail_count+1;
				$display("FAIL @%0t moore hist=%b detect=%b", $time, hist, det_moore);
			end
		end
	endtask
	
	
	task do_reset;  //Kéo reset xuống 0 trong 2 ns rồi thả. Vì reset là không đồng bộ (negedge rst_n trong danh sách sự kiện), FSM về S0 ngay, không chờ clock.
		begin
			@(negedge clk); //đợi cạnh xuống mới kéo rst_n xuống 0, giữ 2 ns rồi thả. Lúc thả, cạnh lên clock kế tiếp còn cách khoảng 3 ns. Reset đã xong hẳn trước khi clock lên.
			rst_n = 0; #2 rst_n = 1;
			hist = 4'b0000;
		end
	endtask
	
	
	initial begin 
		pass_count = 0; fail_count = 0; hist= 4'b0000;
		rst_n = 0; in = 0;
		#12 rst_n = 1;
		
		send(1); send(0); send(1); send(1);
		
		//them 1011 011, luc detect se sang
		send(0); send(1); send(1);
		
		// gan dung: 1010, 1001, 111, se khong sang
		send(1); send(0); send(1); send(0);
		send(0); send(1);
		send(1); send(1);
		
		// reset giua chung: 101 | reset | 1  khong sang, detect khong bat
		send(1); send(0); send(1);
		do_reset;
		send(1);
		
		send(0); send(1); send(1); // detect bat len 1
		
		for(i=0; i<1000; i=i+1) send($urandom_range(0,1));
		
		$display("TOTAL: %0d passed, %0d failed", pass_count, fail_count);
		if(fail_count ==0) $display("All tests passed");
		else $display("Some tests failed");
		$finish;
		
	end
endmodule 