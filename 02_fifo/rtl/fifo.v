module fifo #(
    parameter WIDTH = 8,
    parameter AW    = 3 // cac hso cau hinh, dat truoc input
)(
    input              clk,
    input              rst_n,
    input              wr_en,
    input  [WIDTH-1:0] wdata,
    input              rd_en,
    output reg [WIDTH-1:0] rdata,
    output             full,
    output             empty
);

    reg [WIDTH-1:0] mem [0:(1<<AW)-1]; // reg [7:0] mem [0:7]
    reg [AW:0] wptr;//4bit
    reg [AW:0] rptr;// 4 bit

    assign empty = (wptr == rptr); // assign nghia la noi day, empty luon bang ket qua ben phai, empty se thay doi khi wprt va rptr thay doi
												// bang 1 khi wprt va rptr trung vi tri, nghia la doc het nhung gi da ghi, tuong duong rong
    assign full  = (wptr[AW] != rptr[AW]) && (wptr[AW-1:0] == rptr[AW-1:0]); // day khi khac vong( tuong duong bit thu 3 khac nhau)
																									// va cung o ( tuong duong 3 bit thap giong nhau)
	 

    wire do_wr = wr_en && !full; // neu chua day va co lenh wr_en thi moi duoc wire
    wire do_rd = rd_en && !empty; // ney khac rong va co lenh re_en thi moi doc duoc

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wptr  <= 0;
            rptr  <= 0;
            rdata <= 0;
        end else begin
            if (do_wr) begin
                mem[wptr[AW-1:0]] <= wdata; // AW-1:0 tuong duong 3 bit thap , tuong ung memory se chon tu 0-7
                wptr <= wptr + 1'b1;
            end
            if (do_rd) begin
                rdata <= mem[rptr[AW-1:0]]; // tuong tu nhu tren
                rptr  <= rptr + 1'b1;
            end
        end
    end

endmodule