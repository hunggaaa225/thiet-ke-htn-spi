library ieee;
use ieee.std_logic_1164.all;

entity spim_ip_v2_0 is
    generic (
        HALF_PERIOD          : positive := 50;
        C_S00_AXI_DATA_WIDTH : integer  := 32;
        C_S00_AXI_ADDR_WIDTH : integer  := 4
    );
    port (
        cs_n : out std_logic;
        sclk : out std_logic;
        mosi : out std_logic;

        s00_axi_aclk    : in  std_logic;
        s00_axi_aresetn : in  std_logic;

        s00_axi_awaddr  : in  std_logic_vector(C_S00_AXI_ADDR_WIDTH - 1 downto 0);
        s00_axi_awprot  : in  std_logic_vector(2 downto 0);
        s00_axi_awvalid : in  std_logic;
        s00_axi_awready : out std_logic;

        s00_axi_wdata   : in  std_logic_vector(C_S00_AXI_DATA_WIDTH - 1 downto 0);
        s00_axi_wstrb   : in  std_logic_vector(C_S00_AXI_DATA_WIDTH / 8 - 1 downto 0);
        s00_axi_wvalid  : in  std_logic;
        s00_axi_wready  : out std_logic;

        s00_axi_bresp   : out std_logic_vector(1 downto 0);
        s00_axi_bvalid  : out std_logic;
        s00_axi_bready  : in  std_logic;

        s00_axi_araddr  : in  std_logic_vector(C_S00_AXI_ADDR_WIDTH - 1 downto 0);
        s00_axi_arprot  : in  std_logic_vector(2 downto 0);
        s00_axi_arvalid : in  std_logic;
        s00_axi_arready : out std_logic;

        s00_axi_rdata   : out std_logic_vector(C_S00_AXI_DATA_WIDTH - 1 downto 0);
        s00_axi_rresp   : out std_logic_vector(1 downto 0);
        s00_axi_rvalid  : out std_logic;
        s00_axi_rready  : in  std_logic
    );
end entity spim_ip_v2_0;

architecture rtl of spim_ip_v2_0 is
begin
    u_axi : entity work.spim_ip_v2_0_S00_AXI
        generic map (
            HALF_PERIOD        => HALF_PERIOD,
            C_S_AXI_DATA_WIDTH => C_S00_AXI_DATA_WIDTH,
            C_S_AXI_ADDR_WIDTH => C_S00_AXI_ADDR_WIDTH
        )
        port map (
            cs_n => cs_n,
            sclk => sclk,
            mosi => mosi,

            s_axi_aclk    => s00_axi_aclk,
            s_axi_aresetn => s00_axi_aresetn,

            s_axi_awaddr  => s00_axi_awaddr,
            s_axi_awprot  => s00_axi_awprot,
            s_axi_awvalid => s00_axi_awvalid,
            s_axi_awready => s00_axi_awready,

            s_axi_wdata   => s00_axi_wdata,
            s_axi_wstrb   => s00_axi_wstrb,
            s_axi_wvalid  => s00_axi_wvalid,
            s_axi_wready  => s00_axi_wready,

            s_axi_bresp   => s00_axi_bresp,
            s_axi_bvalid  => s00_axi_bvalid,
            s_axi_bready  => s00_axi_bready,

            s_axi_araddr  => s00_axi_araddr,
            s_axi_arprot  => s00_axi_arprot,
            s_axi_arvalid => s00_axi_arvalid,
            s_axi_arready => s00_axi_arready,

            s_axi_rdata   => s00_axi_rdata,
            s_axi_rresp   => s00_axi_rresp,
            s_axi_rvalid  => s00_axi_rvalid,
            s_axi_rready  => s00_axi_rready
        );
end architecture rtl;