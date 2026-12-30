-- Register map: 0x00 RX_DATA, 0x04 STATUS, 0x08 CLEAR, 0x0C RX_COUNT.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity spis_ip_v1_0_S_AXI is
    generic (
        C_S_AXI_DATA_WIDTH : integer := 32;
        C_S_AXI_ADDR_WIDTH : integer := 4
    );
    port (
        spi_cs_n : in std_logic;
        spi_sclk : in std_logic;
        spi_mosi : in std_logic;

        s_axi_aclk    : in  std_logic;
        s_axi_aresetn : in  std_logic;
        s_axi_awaddr  : in  std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
        s_axi_awprot  : in  std_logic_vector(2 downto 0);
        s_axi_awvalid : in  std_logic;
        s_axi_awready : out std_logic;
        s_axi_wdata   : in  std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
        s_axi_wstrb   : in  std_logic_vector(C_S_AXI_DATA_WIDTH/8-1 downto 0);
        s_axi_wvalid  : in  std_logic;
        s_axi_wready  : out std_logic;
        s_axi_bresp   : out std_logic_vector(1 downto 0);
        s_axi_bvalid  : out std_logic;
        s_axi_bready  : in  std_logic;
        s_axi_araddr  : in  std_logic_vector(C_S_AXI_ADDR_WIDTH-1 downto 0);
        s_axi_arprot  : in  std_logic_vector(2 downto 0);
        s_axi_arvalid : in  std_logic;
        s_axi_arready : out std_logic;
        s_axi_rdata   : out std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
        s_axi_rresp   : out std_logic_vector(1 downto 0);
        s_axi_rvalid  : out std_logic;
        s_axi_rready  : in  std_logic
    );
end entity spis_ip_v1_0_S_AXI;

architecture rtl of spis_ip_v1_0_S_AXI is
    constant RX_DATA  : natural := 16#0#;
    constant STATUS   : natural := 16#4#;
    constant CLEAR    : natural := 16#8#;
    constant RX_COUNT : natural := 16#C#;
    constant OKAY     : std_logic_vector(1 downto 0) := "00";
    constant SLVERR   : std_logic_vector(1 downto 0) := "10";

    signal command     : std_logic_vector(7 downto 0);
    signal valid       : std_logic;
    signal frame_error : std_logic;

    signal received_byte : std_logic_vector(7 downto 0);
    signal received_count : unsigned(31 downto 0);
    signal rx_ready, overrun, bad_frame : std_logic;

    signal active, aw_pending, w_pending : std_logic;
    signal awready, wready, arready : std_logic;
    signal write_addr : unsigned(C_S_AXI_ADDR_WIDTH-1 downto 0);
    signal write_mask, clear_bits : std_logic_vector(2 downto 0);
    signal commit : std_logic;
    signal bvalid, rvalid : std_logic;
    signal bresp, rresp : std_logic_vector(1 downto 0);
    signal rdata : std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
begin
    receiver : entity work.spi_rx
        port map (
            clk         => s_axi_aclk,
            resetn      => s_axi_aresetn,
            cs_n        => spi_cs_n,
            sclk        => spi_sclk,
            mosi        => spi_mosi,
            command     => command,
            valid       => valid,
            frame_error => frame_error
        );

    -- Address and data may arrive on different clock cycles.
    awready <= active and not aw_pending and not bvalid;
    wready  <= active and not w_pending and not bvalid;
    arready <= active and not rvalid;
    commit  <= aw_pending and w_pending;
    clear_bits <= write_mask when commit = '1' and write_addr = CLEAR else "000";

    s_axi_awready <= awready;
    s_axi_wready  <= wready;
    s_axi_bvalid  <= bvalid;
    s_axi_bresp   <= bresp;
    s_axi_arready <= arready;
    s_axi_rvalid  <= rvalid;
    s_axi_rresp   <= rresp;
    s_axi_rdata   <= rdata;

    write_axi : process (s_axi_aclk)
    begin
        if rising_edge(s_axi_aclk) then
            active <= s_axi_aresetn;
            if s_axi_aresetn = '0' then
                aw_pending <= '0';
                w_pending  <= '0';
                write_addr <= (others => '0');
                write_mask <= "000";
                bvalid     <= '0';
                bresp      <= OKAY;
            else
                if awready = '1' and s_axi_awvalid = '1' then
                    write_addr <= unsigned(s_axi_awaddr);
                    aw_pending <= '1';
                end if;

                if wready = '1' and s_axi_wvalid = '1' then
                    w_pending <= '1';
                    if s_axi_wstrb(0) = '1' then
                        write_mask <= s_axi_wdata(2 downto 0);
                    else
                        write_mask <= "000";
                    end if;
                end if;

                if commit = '1' then
                    aw_pending <= '0';
                    w_pending <= '0';
                    bvalid <= '1';
                    if write_addr = CLEAR then
                        bresp <= OKAY;
                    else
                        bresp <= SLVERR;
                    end if;
                elsif s_axi_bready = '1' then
                    bvalid <= '0';
                end if;
            end if;
        end if;
    end process;

    update_registers : process (s_axi_aclk)
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                received_byte  <= (others => '0');
                received_count <= (others => '0');
                rx_ready       <= '0';
                overrun        <= '0';
                bad_frame      <= '0';
            else
                if clear_bits(0) = '1' then rx_ready <= '0'; end if;
                if clear_bits(1) = '1' then overrun  <= '0'; end if;
                if clear_bits(2) = '1' then bad_frame <= '0'; end if;

                -- A simultaneous new event takes priority over clearing.
                if frame_error = '1' then
                    bad_frame <= '1';
                end if;

                if valid = '1' then
                    received_count <= received_count + 1;
                    if rx_ready = '1' and clear_bits(0) = '0' then
                        overrun <= '1';
                    else
                        received_byte <= command;
                        rx_ready <= '1';
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- Capture data at the read-address handshake and retain it until accepted.
    read_axi : process (s_axi_aclk)
        variable read_value : std_logic_vector(C_S_AXI_DATA_WIDTH-1 downto 0);
    begin
        if rising_edge(s_axi_aclk) then
            if s_axi_aresetn = '0' then
                rvalid <= '0';
                rdata  <= (others => '0');
                rresp  <= OKAY;
            elsif arready = '1' and s_axi_arvalid = '1' then
                read_value := (others => '0');
                rvalid <= '1';
                rresp <= OKAY;
                case to_integer(unsigned(s_axi_araddr)) is
                    when RX_DATA  => read_value(7 downto 0) := received_byte;
                    when STATUS   => read_value(2 downto 0) := bad_frame & overrun & rx_ready;
                    when CLEAR    => null;
                    when RX_COUNT => read_value(31 downto 0) := std_logic_vector(received_count);
                    when others   => rresp <= SLVERR;
                end case;
                rdata <= read_value;
            elsif s_axi_rready = '1' then
                rvalid <= '0';
            end if;
        end if;
    end process;
end architecture rtl;
