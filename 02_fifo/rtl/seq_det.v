module seq_det_mealy(
	input clk, rst_n, in,
	output detect
);
	localparam S0 = 2'd0,  S1 = 2'd1, S2=2'd2, S3=2'd3; // tham so cuc bo khong the thay doi, khac voi parameter
	reg[1:0] state, next; // stage trang thai hien tai, next trang thai se chuyen toi
	
	always @(posedge clk or negedge rst_n)
		if(!rst_n) state <= S0; // neu co reset thi ve s0
		else state <= next;
		
	always @(*) begin // mach to hop    1 0 1 1
		case(state)
		S0: next = in ? S1 : S0; // neu in=1 thi sang S1, khong thi  0 chua dung
		S1: next = in ? S1 : S2; // 1roi, neu in = 0 thi dung nhay sang s2, ta duoc 10, con 11 thi quay ve S1, vi chi co 1
		S2: next = in ? S3 : S0; // dang la 10, muon no in=1 de sang s3, 101, con neu in = 0 thi 100, nen quay ve s0 
		S3: next = in ? S1 : S2;  // dang la 101, muon in=1 thi dung, va kiem tra bat dau xem lan sau, 1011, ne quay ve s1, con 0 thi 1010, quya ve s2
		default: next = S0; // trang thai la ve s0
		
		endcase
	end
	
	assign detect = (state ==S3) && in;  // khi state la 101 va in la 1 , thi dectect se bat len 1
	
endmodule 




module seq_det_moore(
	input clk, rst_n, in,
	output detect
);

	localparam S0=3'd0, S1=3'd1, S2=3'd2, S3= 3'd3, S4=3'd4;
	reg [2:0] state, next;
	
	always @(posedge clk or negedge rst_n) 
		if(!rst_n) state <= S0;
		else state <= next;
		
	always @(*) begin // 1 0 1 1 
		case(state)
			S0: next = in ? S1 : S0;
			S1: next = in ? S1 : S2;
			S2: next = in ? S3 : S0;
			S3: next = in ? S4 : S2;
			S4: next = in ? S1 : S2;
			default : next = S0;
			
			
		endcase
	end
	
	assign detect = (state == S4);
	
endmodule 