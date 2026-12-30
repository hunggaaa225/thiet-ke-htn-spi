# Arty A7-35T: JA is SPI TX, JD is SPI RX.
# Board Automation already handles sys_clock, reset and usb_uart.
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property -dict {PACKAGE_PIN G13 IOSTANDARD LVCMOS33} [get_ports ja_cs_n]
set_property -dict {PACKAGE_PIN B11 IOSTANDARD LVCMOS33} [get_ports ja_mosi]
set_property -dict {PACKAGE_PIN D12 IOSTANDARD LVCMOS33} [get_ports ja_sclk]
set_property -dict {PACKAGE_PIN D4 IOSTANDARD LVCMOS33} [get_ports jd_cs_n]
set_property -dict {PACKAGE_PIN D3 IOSTANDARD LVCMOS33} [get_ports jd_mosi]
set_property -dict {PACKAGE_PIN F3 IOSTANDARD LVCMOS33} [get_ports jd_sclk]
set_property PULLUP true [get_ports jd_cs_n]
set_property PULLDOWN true [get_ports {jd_sclk jd_mosi}]
set_false_path -from [get_ports {jd_cs_n jd_sclk jd_mosi}]
