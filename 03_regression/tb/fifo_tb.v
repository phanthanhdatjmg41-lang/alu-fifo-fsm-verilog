`timescale 1ns/1ps

module fifo_tb;

    reg        clk, rst_n, wr_en, rd_en;
    reg  [7:0] wdata;
    wire [7:0] rdata;
    wire       full, empty;

    fifo dut (.clk(clk), .rst_n(rst_n), .wr_en(wr_en), .rd_en(rd_en),
              .wdata(wdata), .rdata(rdata), .full(full), .empty(empty));

    initial clk = 0;
    always #5 clk = ~clk;

    reg [7:0] m [0:4095]; // m la memory_tb 4096 o nen khong bao gio day
    integer mw, mr, cnt; // mw so lan da ghi, mr so lan da doc, 2 con tro, cnt = mw- mr
    reg [7:0] exp_rdata; // gia tri data mong doi
    reg       did_rd;
    integer pass_count, fail_count, i; //dem so lan kiemtra dung sai, i la bien dem cho vong for
	 
	 localparam DEPTH = 8;
	 
	 
	 integer seed, seed0, num_rand, log, mode, pw, pr; // mode: che do ngau nhien, pw, pr: xac xuat ghi doc(phan tram)
	 integer n_overflow, n_underflow, n_simul, n_full, n_empty; // tran, thieu, dong thoi, day, rong

    task cycle; // ba dau vao
        input       w; //co ghi khong
        input       r; //co doc khogn
        input [7:0] d; // du lieu ghi
        begin
            @(negedge clk); // cho canh xuong cua clk roi dua vao fifo
            wr_en = w; rd_en = r; wdata = d;
            @(posedge clk); // cho canh len cua xung clk, day luc fifo nhan lenh va cap nhat
            cnt = mw - mr;
				if( w && (cnt ==DEPTH)) n_overflow = n_overflow +1;
				if( r && cnt == 0) n_underflow = n_underflow + 1;
				if( r  && w ) n_simul = n_simul + 1;
				
				
            did_rd = (r && cnt > 0); // khi ghi lon hon doc, thi cnt>0, luc nay co the doc duoc, va co tin hieu r
            if (did_rd) begin
                exp_rdata = m[mr];
                mr = mr + 1;
            end
            if (w && cnt < DEPTH) begin // khi co lenh ghi va chua day <8, (co 8 o ma 8 o da ghi thi day dung roi)
                m[mw] = d;
                mw = mw + 1;
            end
            #1; // 1 ns de tinh
				
            cnt = mw - mr; // tinh lai cnt
				if (cnt == DEPTH) n_full  = n_full + 1;   // dem sau khi cnt moi
				if (cnt == 0)     n_empty = n_empty + 1;
				
            if (full === (cnt == DEPTH) && empty === (cnt == 0) && // full that phai bang mo hinh no day =8, rong phai bang mohinh noi rong =0
                (!did_rd || rdata === exp_rdata)) //  gia tri that = gia tri mong doi, va co tinh hieu doc that did_rd
					 begin
                pass_count = pass_count + 1;
					 $fdisplay(log, "Pass: @%0t: w=%0b r=%0b d=%h cnt=%0d", $time, w , r , d, cnt );
					 
            end else begin
                fail_count = fail_count + 1;
                $display("FAIL @%0t: w=%b r=%b d=%h | full=%b empty=%b rdata=%h | expected full=%b empty=%b rdata=%h",
                         $time, w, r, d, full, empty, rdata, (cnt == DEPTH), (cnt == 0), exp_rdata);
                $fdisplay(log, "FAIL @%0t: w=%b r=%b d=%h | full=%b empty=%b rdata=%h | expected full=%b empty=%b rdata=%h",
                         $time, w, r, d, full, empty, rdata, (cnt == DEPTH), (cnt == 0), exp_rdata);
            end
        end
    endtask
	 
	 
	 task report;
		begin
			$display("--------------------");
			$display("FIFO seed=%0d random=%0d", seed0, num_rand);
			$display("FIFO coverage: full=%0d empty=%0d overflow=%0d underflow=%0d simul_rw=%0d", 
											n_full, n_empty, n_overflow, n_underflow, n_simul);
			$display("FIFO TOTAL: %0d passed, %0d failed", pass_count, fail_count);
			$fdisplay(log, "TOTAL: %0d passed, %0d failed (seed=%0d)", pass_count, fail_count, seed0);
			if (fail_count == 0) $display("RESULT: PASS");
			else                 $display("RESULT: FAIL");
		end
	endtask

    initial begin
        pass_count = 0; fail_count = 0; mw = 0; mr = 0; //dat cai tinh hieu testbench ve 0,  neu khong dat cac tin hieu ban dau se mang gia tri x(chua xac dinh) , cong 1 vao x vao van la x, vo nghia
        n_overflow = 0; n_underflow = 0; n_full = 0; n_empty = 0; n_simul = 0;
		  if(!$value$plusargs("SEED=%d", seed)) seed = 1;
		  if(!$value$plusargs("N=%d", num_rand)) num_rand = 2000;
		  seed0 = seed;
		  log = $fopen("logs/fifo.log"); 	
		  $fdisplay(log, "FIFO test, seed=%0d random=%0d", seed0, num_rand);
		  rst_n = 0; wr_en = 0; rd_en = 0; wdata = 0; // cac tin hieu fifo o trang thai nghi
																	// dang reset, chua ghi, chua doc, dulieu  la 0, neu khong khai bao, mac dinh cung la x
        #12 rst_n = 1; // cho reset

        cycle(0, 0, 8'h00); // khong lam gi, chi xem trang thai sau reset(phai rong)
        cycle(0, 1, 8'h00); //doc khi rong, bo qua
        cycle(1, 0, 8'hA0);// ghi 3l
        cycle(1, 0, 8'hA1);
        cycle(1, 0, 8'hA2);
        cycle(0, 1, 8'h00);// doc 3l
        cycle(0, 1, 8'h00);
        cycle(0, 1, 8'h00);

        // ---- Buoc 2c: cac ca bien ----
        // Ca 2: doc khi rong (underflow), phai bi bo qua
        cycle(0, 1, 8'h00);
        cycle(0, 1, 8'h00);
        // Ca 3: ghi day 8 phan tu, o thu 8 xong thi full=1
        for (i = 0; i < 8; i = i + 1) cycle(1, 0, 8'hA0 + i);
        // Ca 4: ghi them khi day (tran, overflow), du lieu cu khong bi de
        cycle(1, 0, 8'hFF);
        cycle(1, 0, 8'hEE);
        // Ca 5: doc het 8 phan tu, ra dung thu tu A0..A7, cuoi cung empty=1
        for (i = 0; i < 8; i = i + 1) cycle(0, 1, 8'h00);
        // Ca 6: doc them khi vua het, van rong
        cycle(0, 1, 8'h00);
        // Ca 7: doc ghi dong thoi o giua, so phan tu khong doi
        for (i = 0; i < 3; i = i + 1) cycle(1, 0, 8'h10 + i);
        for (i = 0; i < 4; i = i + 1) cycle(1, 1, 8'h20 + i);
        // Ca 8: doc ghi dong thoi khi day, chi doc duoc, ghi bi chan
        while (mw - mr < 8) cycle(1, 0, 8'h30 + (mw - mr));
        cycle(1, 1, 8'h77);
        cycle(1, 1, 8'h78);
        // Ca 9: doc ghi dong thoi khi rong, chi ghi duoc, doc bi chan
        while (mw - mr > 0) cycle(0, 1, 8'h00);
        cycle(1, 1, 8'h55);
        cycle(0, 1, 8'h00);

        // ---- Buoc 2d: ngau nhien ----
        // 2000 chu ky, moi chu ky ngau nhien co ghi khong, co doc khong, du lieu gi
        for(i=0; i < num_rand; i = i + 1) begin
			mode = (i / 100) % 3;
			case(mode)
				0: begin pw = 50; pr = 50; end
				1: begin pw = 80; pr = 20; end
				default: begin pw = 20; pr = 80; end
			endcase
			
			cycle(({$random(seed)} % 100) < pw, // ghi voi xs pw%
					({$random(seed)} % 100) < pr, // doc voi cs pr%
					$random(seed));//data
			end

        report;
		  $fclose(log);
		  $finish;
    end

endmodule