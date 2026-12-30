----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 12/26/2026 10:22:10 PM
-- Design Name: 
-- Module Name: spi_rx - Behavioral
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
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity spi_rx is
    Port (
        clk         : in  STD_LOGIC;
        resetn      : in  STD_LOGIC;
        cs_n        : in  STD_LOGIC;
        sclk        : in  STD_LOGIC;
        mosi        : in  STD_LOGIC;
        command     : out STD_LOGIC_VECTOR(7 downto 0);
        valid       : out STD_LOGIC;
        frame_error : out STD_LOGIC
    );
end spi_rx;

architecture Behavioral of spi_rx is

    signal cs_sync, sclk_sync, data_sync : STD_LOGIC_VECTOR(1 downto 0);
    signal prev_cs, prev_sclk : STD_LOGIC;
    signal shift : STD_LOGIC_VECTOR(7 downto 0);
    signal count : UNSIGNED(3 downto 0);

    attribute ASYNC_REG : string;
    attribute ASYNC_REG of cs_sync, sclk_sync, data_sync : signal is "TRUE";

begin

    process (clk)
    begin
        if rising_edge(clk) then
            if resetn = '0' then
                cs_sync     <= "11";
                sclk_sync   <= "00";
                data_sync   <= "00";
                prev_cs     <= '1';
                prev_sclk   <= '0';
                shift       <= (others => '0');
                count       <= (others => '0');
                command     <= (others => '0');
                valid       <= '0';
                frame_error <= '0';
            else
                -- Dong bo dau vao va luu trang thai truoc.
                cs_sync   <= cs_sync(0) & cs_n;
                sclk_sync <= sclk_sync(0) & sclk;
                data_sync <= data_sync(0) & mosi;
                prev_cs   <= cs_sync(1);
                prev_sclk <= sclk_sync(1);

                -- Mac dinh tat co de moi lan bao chi dai mot chu ky.
                valid       <= '0';
                frame_error <= '0';

                if cs_sync(1) = '1' then
                    -- CS_n vua len cao: kiem tra so bit trong khung.
                    if prev_cs = '0' then
                        if count = 8 then
                            command <= shift;
                            valid   <= '1';
                        else
                            frame_error <= '1';
                        end if;
                    end if;
                    count <= (others => '0');

                elsif sclk_sync(1) = '1' and prev_sclk = '0' then
                    -- CS_n dang thap va SCLK vua len: doc mot bit.
                    if count < 8 then
                        shift <= shift(6 downto 0) & data_sync(1);
                    end if;
                    if count < 9 then
                        count <= count + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

end Behavioral;
