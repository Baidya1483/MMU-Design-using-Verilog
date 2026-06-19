## Master Clock Configuration Setup
set_property PACKAGE_PIN W5 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]

## System Active Low Master Reset
set_property PACKAGE_PIN U18 [get_ports rst_n]
set_property IOSTANDARD LVCMOS33 [get_ports rst_n]

## Translation Core Operational Mode Switches [cite: 897, 898]
set_property PACKAGE_PIN V17 [get_ports translate_en]
set_property IOSTANDARD LVCMOS33 [get_ports translate_en]
set_property PACKAGE_PIN V16 [get_ports en]
set_property IOSTANDARD LVCMOS33 [get_ports en]

## Status Indicators and Exception Flag LED Mapping [cite: 899]
set_property PACKAGE_PIN U16 [get_ports rsp_valid]
set_property IOSTANDARD LVCMOS33 [get_ports rsp_valid]
set_property PACKAGE_PIN L1 [get_ports rsp_fault]
set_property IOSTANDARD LVCMOS33 [get_ports rsp_fault]
set_property PACKAGE_PIN P1 [get_ports rsp_xfault]
set_property IOSTANDARD LVCMOS33 [get_ports rsp_xfault]