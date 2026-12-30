----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/26/2026 10:46:07 PM
-- Design Name: 
-- Module Name: spi_tx - Behavioral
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

entity spi_tx is
    generic (
        HALF_PERIOD : positive := 50
    );
    port (
        clk     : in  STD_LOGIC;
        resetn  : in  STD_LOGIC;
        tx_data : in  STD_LOGIC_VECTOR(7 downto 0);
        start   : in  STD_LOGIC;
        busy    : out STD_LOGIC;
        done    : out STD_LOGIC;
        cs_n    : out STD_LOGIC;
        sclk    : out STD_LOGIC;
        mosi    : out STD_LOGIC
    );
end spi_tx;

architecture Behavioral of spi_tx is
    type state_type is (idle, clock_low, clock_high, finish_frame, cs_gap);
    signal state     : state_type;
    signal timer     : natural range 0 to HALF_PERIOD - 1;
    signal tx_shift  : STD_LOGIC_VECTOR(7 downto 0);
    signal bit_index : natural range 0 to 7;
begin
    busy <= '0' when state = idle else '1';

    process (clk)
    begin
        if rising_edge(clk) then
            done <= '0';

            if resetn = '0' then
                state     <= idle;
                timer     <= 0;
                tx_shift  <= (others => '0');
                bit_index <= 7;
                cs_n      <= '1';
                sclk      <= '0';
                mosi      <= '0';

            elsif state = idle then
                timer <= 0;

                if start = '1' then
                    tx_shift  <= tx_data;
                    bit_index <= 7;
                    cs_n      <= '0';
                    mosi      <= tx_data(7);
                    state     <= clock_low;
                end if;

            elsif timer = HALF_PERIOD - 1 then
                timer <= 0;

                case state is
                    when clock_low =>
                        sclk  <= '1';
                        state <= clock_high;

                    when clock_high =>
                        sclk <= '0';

                        if bit_index = 0 then
                            state <= finish_frame;
                        else
                            tx_shift  <= tx_shift(6 downto 0) & '0';
                            mosi      <= tx_shift(6);
                            bit_index <= bit_index - 1;
                            state     <= clock_low;
                        end if;

                    when finish_frame =>
                        cs_n  <= '1';
                        mosi  <= '0';
                        state <= cs_gap;

                    when cs_gap =>
                        state <= idle;
                        done  <= '1';

                    when idle =>
                        null;
                end case;

            else
                timer <= timer + 1;
            end if;
        end if;
    end process;
end Behavioral;