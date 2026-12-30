--Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2022.2 (win64) Build 3671981 Fri Oct 14 05:00:03 MDT 2022
--Date        : Sun Dec 27 23:42:23 2026
--Host        : DESKTOP-SI4A4P4 running 64-bit major release  (build 9200)
--Command     : generate_target design_1_wrapper.bd
--Design      : design_1_wrapper
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity design_1_wrapper is
  port (
    ja_cs_n : out STD_LOGIC;
    ja_mosi : out STD_LOGIC;
    ja_sclk : out STD_LOGIC;
    jd_cs_n : in STD_LOGIC;
    jd_mosi : in STD_LOGIC;
    jd_sclk : in STD_LOGIC;
    reset : in STD_LOGIC;
    sys_clock : in STD_LOGIC;
    usb_uart_rxd : in STD_LOGIC;
    usb_uart_txd : out STD_LOGIC
  );
end design_1_wrapper;

architecture STRUCTURE of design_1_wrapper is
  component design_1 is
  port (
    usb_uart_rxd : in STD_LOGIC;
    usb_uart_txd : out STD_LOGIC;
    sys_clock : in STD_LOGIC;
    reset : in STD_LOGIC;
    ja_cs_n : out STD_LOGIC;
    ja_sclk : out STD_LOGIC;
    ja_mosi : out STD_LOGIC;
    jd_cs_n : in STD_LOGIC;
    jd_sclk : in STD_LOGIC;
    jd_mosi : in STD_LOGIC
  );
  end component design_1;
begin
design_1_i: component design_1
     port map (
      ja_cs_n => ja_cs_n,
      ja_mosi => ja_mosi,
      ja_sclk => ja_sclk,
      jd_cs_n => jd_cs_n,
      jd_mosi => jd_mosi,
      jd_sclk => jd_sclk,
      reset => reset,
      sys_clock => sys_clock,
      usb_uart_rxd => usb_uart_rxd,
      usb_uart_txd => usb_uart_txd
    );
end STRUCTURE;
