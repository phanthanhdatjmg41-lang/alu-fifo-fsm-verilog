add wave -radix hex    /alu_tb/a
add wave -radix hex    /alu_tb/b
add wave -radix binary /alu_tb/op
add wave -radix hex    /alu_tb/result
add wave               /alu_tb/zero
run -all
wave zoom range 0ns 100ns
