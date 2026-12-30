----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/26/2026 10:49:55 PM
-- Design Name: 
-- Module Name: tb_spi_link - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity tb_spi_link is
--  Port ( );
end tb_spi_link;

architecture sim of tb_spi_link is
    signal clk         : STD_LOGIC := '0';
    signal resetn      : STD_LOGIC := '0';
    signal start       : STD_LOGIC := '0';
    signal tx_data     : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');
    signal busy        : STD_LOGIC;
    signal done        : STD_LOGIC;
    signal cs_n        : STD_LOGIC;
    signal sclk        : STD_LOGIC;
    signal mosi        : STD_LOGIC;
    signal command     : STD_LOGIC_VECTOR(7 downto 0);
    signal valid       : STD_LOGIC;
    signal frame_error : STD_LOGIC;
    signal finished    : boolean := false;
begin
    clk <= not clk after 5 ns when not finished else '0';

    u_master : entity work.spi_tx(Behavioral)
        generic map (HALF_PERIOD => 50)
        port map (
            clk     => clk,
            resetn  => resetn,
            tx_data => tx_data,
            start   => start,
            busy    => busy,
            done    => done,
            cs_n    => cs_n,
            sclk    => sclk,
            mosi    => mosi
        );

    u_slave : entity work.spi_rx(Behavioral)
        port map (
            clk         => clk,
            resetn      => resetn,
            cs_n        => cs_n,
            sclk        => sclk,
            mosi        => mosi,
            command     => command,
            valid       => valid,
            frame_error => frame_error
        );

    stimulus : process
        procedure send_and_check(value : in STD_LOGIC_VECTOR(7 downto 0)) is
        begin
            wait until falling_edge(clk);
            assert busy = '0' and cs_n = '1' and sclk = '0'
                report "FAIL: Master chua san sang"
                severity failure;

            tx_data <= value;
            start   <= '1';

            wait until falling_edge(clk);
            start   <= '0';
            tx_data <= not value;  -- Kiem tra byte da duoc chot khi start.

            assert busy = '1' and cs_n = '0' and sclk = '0'
                report "FAIL: Master chua mo khung Mode 0"
                severity failure;

            for i in 7 downto 0 loop
                wait until rising_edge(sclk) for 2 us;
                assert rising_edge(sclk) and cs_n = '0' and mosi = value(i)
                    report "FAIL: Sai bit MOSI hoac thieu canh SCLK"
                    severity failure;
            end loop;

            wait until cs_n = '1' or rising_edge(sclk) for 2 us;
            assert cs_n = '1' and sclk = '0'
                report "FAIL: Khung co them xung hoac CS_n chua nha"
                severity failure;

            wait until valid = '1' or frame_error = '1' for 1 us;
            assert valid = '1' and command = value and frame_error = '0'
                report "FAIL: Slave nhan sai byte hoac bao loi khung"
                severity failure;

            wait until done = '1' for 2 us;
            assert done = '1'
                report "FAIL: Master thieu xung done"
                severity failure;

            wait until falling_edge(clk);
            assert done = '1' and busy = '0'
                report "FAIL: Master chua tro ve trang thai ranh"
                severity failure;

            wait until falling_edge(clk);
            assert done = '0'
                report "FAIL: done keo dai hon mot chu ky clk"
                severity failure;
        end procedure;
    begin
        wait for 50 ns;
        wait until falling_edge(clk);
        resetn <= '1';

        send_and_check(x"06");
        report "PASS: Slave nhan 0x06" severity note;

        send_and_check(x"A5");
        report "PASS: Slave nhan 0xA5" severity note;

        finished <= true;
        wait;
    end process;
end sim;