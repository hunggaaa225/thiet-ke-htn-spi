library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity spim_ip_v2_0_S00_AXI is
    generic (
        HALF_PERIOD        : positive := 50;
        C_S_AXI_DATA_WIDTH : integer  := 32;
        C_S_AXI_ADDR_WIDTH : integer  := 4
    );
    port (
        cs_n : out std_logic;
        sclk : out std_logic;
        mosi : out std_logic;

        s_axi_aclk    : in  std_logic;
        s_axi_aresetn : in  std_logic;

        s_axi_awaddr  : in  std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0);
        s_axi_awprot  : in  std_logic_vector(2 downto 0);
        s_axi_awvalid : in  std_logic;
        s_axi_awready : out std_logic;

        s_axi_wdata   : in  std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);
        s_axi_wstrb   : in  std_logic_vector(C_S_AXI_DATA_WIDTH / 8 - 1 downto 0);
        s_axi_wvalid  : in  std_logic;
        s_axi_wready  : out std_logic;

        s_axi_bresp   : out std_logic_vector(1 downto 0);
        s_axi_bvalid  : out std_logic;
        s_axi_bready  : in  std_logic;

        s_axi_araddr  : in  std_logic_vector(C_S_AXI_ADDR_WIDTH - 1 downto 0);
        s_axi_arprot  : in  std_logic_vector(2 downto 0);
        s_axi_arvalid : in  std_logic;
        s_axi_arready : out std_logic;

        s_axi_rdata   : out std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);
        s_axi_rresp   : out std_logic_vector(1 downto 0);
        s_axi_rvalid  : out std_logic;
        s_axi_rready  : in  std_logic
    );
end entity spim_ip_v2_0_S00_AXI;

architecture rtl of spim_ip_v2_0_S00_AXI is
    constant TX_DATA_OFFSET : natural := 16#00#;
    constant CTRL_OFFSET    : natural := 16#04#;
    constant STATUS_OFFSET  : natural := 16#08#;

    constant OKAY   : std_logic_vector(1 downto 0) := "00";
    constant SLVERR : std_logic_vector(1 downto 0) := "10";

    signal tx_data_reg : std_logic_vector(7 downto 0);
    signal start_pulse : std_logic;
    signal tx_busy     : std_logic;
    signal tx_done     : std_logic;
    signal busy_status : std_logic;
    signal done_latch  : std_logic;

    signal awready, wready, arready : std_logic;
    signal have_aw, have_w          : std_logic;
    signal write_address           : unsigned(C_S_AXI_ADDR_WIDTH - 1 downto 0);
    signal write_byte              : std_logic_vector(7 downto 0);
    signal write_byte_enable       : std_logic;

    signal bvalid, rvalid : std_logic;
    signal bresp, rresp   : std_logic_vector(1 downto 0);
    signal rdata          : std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);
begin
    u_tx : entity work.spi_tx(Behavioral)
        generic map (
            HALF_PERIOD => HALF_PERIOD
        )
        port map (
            clk     => s_axi_aclk,
            resetn  => s_axi_aresetn,
            tx_data => tx_data_reg,
            start   => start_pulse,
            busy    => tx_busy,
            done    => tx_done,
            cs_n    => cs_n,
            sclk    => sclk,
            mosi    => mosi
        );

    -- BUSY also covers the cycle in which START is pending.
    busy_status <= tx_busy or start_pulse;

    awready <= s_axi_aresetn and not have_aw and not bvalid;
    wready  <= s_axi_aresetn and not have_w and not bvalid;
    arready <= s_axi_aresetn and not rvalid;

    s_axi_awready <= awready;
    s_axi_wready  <= wready;
    s_axi_bvalid  <= bvalid;
    s_axi_bresp   <= bresp;
    s_axi_arready <= arready;
    s_axi_rvalid  <= rvalid;
    s_axi_rdata   <= rdata;
    s_axi_rresp   <= rresp;

    write_axi : process (s_axi_aclk)
    begin
        if rising_edge(s_axi_aclk) then
            start_pulse <= '0';

            if s_axi_aresetn = '0' then
                have_aw           <= '0';
                have_w            <= '0';
                write_address     <= (others => '0');
                write_byte        <= (others => '0');
                write_byte_enable <= '0';
                tx_data_reg       <= (others => '0');
                done_latch        <= '0';
                bvalid            <= '0';
                bresp             <= OKAY;

            else
                if tx_done = '1' then
                    done_latch <= '1';
                end if;

                -- The write address and write data can arrive separately.
                if awready = '1' and s_axi_awvalid = '1' then
                    write_address <= unsigned(s_axi_awaddr);
                    have_aw       <= '1';
                end if;

                if wready = '1' and s_axi_wvalid = '1' then
                    write_byte        <= s_axi_wdata(7 downto 0);
                    write_byte_enable <= s_axi_wstrb(0);
                    have_w            <= '1';
                end if;

                if have_aw = '1' and have_w = '1' then
                    have_aw <= '0';
                    have_w  <= '0';
                    bvalid  <= '1';
                    bresp   <= OKAY;

                    case to_integer(write_address) is
                        when TX_DATA_OFFSET =>
                            if write_byte_enable = '1' then
                                tx_data_reg <= write_byte;
                            end if;

                        when CTRL_OFFSET =>
                            if write_byte_enable = '1' and write_byte(0) = '1' then
                                if busy_status = '0' then
                                    start_pulse <= '1';
                                    done_latch  <= '0';
                                else
                                    bresp <= SLVERR;
                                end if;
                            end if;

                        when others =>
                            bresp <= SLVERR;
                    end case;

                elsif bvalid = '1' and s_axi_bready = '1' then
                    bvalid <= '0';
                end if;
            end if;
        end if;
    end process write_axi;

    read_axi : process (s_axi_aclk)
        variable value_at_address : std_logic_vector(C_S_AXI_DATA_WIDTH - 1 downto 0);
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                rvalid <= '0';
                rdata  <= (others => '0');
                rresp  <= OKAY;

            elsif arready = '1' and s_axi_arvalid = '1' then
                value_at_address := (others => '0');
                rvalid <= '1';
                rresp  <= OKAY;

                case to_integer(unsigned(s_axi_araddr)) is
                    when TX_DATA_OFFSET =>
                        value_at_address(7 downto 0) := tx_data_reg;

                    when CTRL_OFFSET =>
                        null;

                    when STATUS_OFFSET =>
                        value_at_address(0) := busy_status;
                        value_at_address(1) := done_latch or tx_done;

                    when others =>
                        rresp <= SLVERR;
                end case;

                rdata <= value_at_address;

            elsif rvalid = '1' and s_axi_rready = '1' then
                rvalid <= '0';
            end if;
        end if;
    end process read_axi;
end architecture rtl;