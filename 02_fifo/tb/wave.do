add wave               /fifo_tb/clk
add wave               /fifo_tb/rst_n
add wave               /fifo_tb/wr_en
add wave -radix hex    /fifo_tb/wdata
add wave               /fifo_tb/rd_en
add wave -radix hex    /fifo_tb/rdata
add wave               /fifo_tb/full
add wave               /fifo_tb/empty
run -all
wave zoom range 100ns 320ns
