add wave /seq_det_tb/clk
add wave /seq_det_tb/rst_n
add wave /seq_det_tb/in
add wave /seq_det_tb/det_mealy
add wave /seq_det_tb/det_moore
run -all
wave zoom range 0ns 160ns
