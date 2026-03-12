----------------------------------------------------------------------------------
--                                 _             _
--                                | |_  ___ _ __(_)__ _
--                                | ' \/ -_) '_ \ / _` |
--                                |_||_\___| .__/_\__,_|
--                                         |_|
--
----------------------------------------------------------------------------------
--
-- Company: HEPIA // HES-SO
-- Authors: Tom Andrivet <tom.andrivet@hes-so.ch>
--          Francesco Corvaglia <francesc.corvagli@hes-so.ch>
--
-- Module Name: axi4lite_vga - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: axi4lite_vga
--
-- Last update: 2026-02-26
--
---------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity axi4lite_vga is
  generic (
    C_AXI_DATA_WIDTH : integer := 32; -- Register bank data width
    C_AXI_ADDR_WIDTH : integer := 32;  -- Register bank address width
    C_DATA_WIDTH : integer := 32; -- Register bank data width
    C_ADDR_WIDTH : integer := 4  -- Register bank address width    
    );
  port (
    s_axi_aclk      : in  std_logic;
    s_axi_aresetn   : in  std_logic;
    -- AXI4-Lite Write interface
    s_axi_awaddr    : in  std_logic_vector(C_AXI_ADDR_WIDTH-1 downto 0);
    s_axi_awvalid   : in  std_logic;
    s_axi_awready   : out std_logic;
    s_axi_wdata     : in  std_logic_vector(C_AXI_DATA_WIDTH-1 downto 0);
    s_axi_wstrb     : in  std_logic_vector(C_AXI_DATA_WIDTH/8-1 downto 0);
    s_axi_wvalid    : in  std_logic;
    s_axi_wready    : out std_logic;
    s_axi_bresp     : out std_logic_vector(1 downto 0);
    s_axi_bvalid    : out std_logic;
    s_axi_bready    : in  std_logic;
    -- AXI4-Lite Read interface
    s_axi_araddr    : in  std_logic_vector(C_AXI_ADDR_WIDTH-1 downto 0);
    s_axi_arvalid   : in  std_logic;
    s_axi_arready   : out std_logic;
    s_axi_rdata     : out std_logic_vector(C_AXI_DATA_WIDTH-1 downto 0);
    s_axi_rresp     : out std_logic_vector(1 downto 0);
    s_axi_rvalid    : out std_logic;
    s_axi_rready    : in  std_logic;
    -- VGA interface
    vga_wr_x        : out std_logic_vector(8 downto 0);
    vga_wr_y        : out std_logic_vector(8 downto 0);
    vga_wr_data     : out std_logic_vector(11 downto 0);
    vga_wr_cmd      : out std_logic
    );
end axi4lite_vga;


architecture arch of axi4lite_vga is

  ---------------------------------------------------------------------------------
  -- AXI4-Lite interface
  ---------------------------------------------------------------------------------
  component axi4lite_if is
    generic (
      C_DATA_WIDTH : integer := 32;
      C_ADDR_WIDTH : integer := 4
      );
    port (
      s_axi_aclk    : in  std_logic;
      s_axi_aresetn : in  std_logic;
      s_axi_awaddr  : in  std_logic_vector(C_AXI_ADDR_WIDTH-1 downto 0);
      s_axi_awvalid : in  std_logic;
      s_axi_awready : out std_logic;
      s_axi_wdata   : in  std_logic_vector(C_AXI_DATA_WIDTH-1 downto 0);
      s_axi_wstrb   : in  std_logic_vector(C_AXI_DATA_WIDTH/8-1 downto 0);
      s_axi_wvalid  : in  std_logic;
      s_axi_wready  : out std_logic;
      s_axi_bresp   : out std_logic_vector(1 downto 0);
      s_axi_bvalid  : out std_logic;
      s_axi_bready  : in  std_logic;
      s_axi_araddr  : in  std_logic_vector(C_AXI_ADDR_WIDTH-1 downto 0);
      s_axi_arvalid : in  std_logic;
      s_axi_arready : out std_logic;
      s_axi_rdata   : out std_logic_vector(C_AXI_DATA_WIDTH-1 downto 0);
      s_axi_rresp   : out std_logic_vector(1 downto 0);
      s_axi_rvalid  : out std_logic;
      s_axi_rready  : in  std_logic;
      wr_valid_o    : out std_logic;
      wr_addr_o     : out std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
      wr_data_o     : out std_logic_vector((C_DATA_WIDTH - 1) downto 0);
      rd_valid_o    : out std_logic;
      rd_addr_o     : out std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
      rd_data_i     : in  std_logic_vector((C_DATA_WIDTH - 1) downto 0));
  end component axi4lite_if;
  
    ---------------------------------------------------------------------------------
    -- VGA registers
    ---------------------------------------------------------------------------------
    component vga_regs is
        generic (
            C_DATA_WIDTH : integer;
            C_ADDR_WIDTH : integer
        );
        port (
            clk_i       : in  std_logic;
            resetn      : in  std_logic;
            wr_valid_i  : in  std_logic;
            wr_addr_i   : in  std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
            wr_data_i   : in  std_logic_vector((C_DATA_WIDTH - 1) downto 0);
            rd_valid_i  : in  std_logic;
            rd_addr_i   : in  std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
            rd_data_o   : out std_logic_vector((C_DATA_WIDTH - 1) downto 0);
            wr_x        : out std_logic_vector(8 downto 0);
            wr_y        : out std_logic_vector(8 downto 0);
            wr_data     : out std_logic_vector(11 downto 0);
            wr_cmd      : out std_logic
        );
    end component vga_regs;
    
    -- Signaux internes AXI -> regs
    signal wr_valid : std_logic;
    signal wr_addr  : std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
    signal wr_data  : std_logic_vector((C_DATA_WIDTH - 1) downto 0);
    signal rd_valid : std_logic;
    signal rd_addr  : std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
    signal rd_data  : std_logic_vector((C_DATA_WIDTH - 1) downto 0);

begin

  ---------------------------------------------------------------------------------
  -- AXI4-Lite interface
  ---------------------------------------------------------------------------------
  axi4lite_if_i : axi4lite_if
    generic map (
      C_DATA_WIDTH => C_DATA_WIDTH,
      C_ADDR_WIDTH => C_ADDR_WIDTH
      )
    port map (
      s_axi_aclk    => s_axi_aclk,
      s_axi_aresetn => s_axi_aresetn,
      s_axi_awaddr  => s_axi_awaddr,
      s_axi_awvalid => s_axi_awvalid,
      s_axi_awready => s_axi_awready,
      s_axi_wdata   => s_axi_wdata,
      s_axi_wstrb   => s_axi_wstrb,
      s_axi_wvalid  => s_axi_wvalid,
      s_axi_wready  => s_axi_wready,
      s_axi_bresp   => s_axi_bresp,
      s_axi_bvalid  => s_axi_bvalid,
      s_axi_bready  => s_axi_bready,
      s_axi_araddr  => s_axi_araddr,
      s_axi_arvalid => s_axi_arvalid,
      s_axi_arready => s_axi_arready,
      s_axi_rdata   => s_axi_rdata,
      s_axi_rresp   => s_axi_rresp,
      s_axi_rvalid  => s_axi_rvalid,
      s_axi_rready  => s_axi_rready,
      wr_valid_o    => wr_valid,
      wr_addr_o     => wr_addr,
      wr_data_o     => wr_data,
      rd_valid_o    => rd_valid,
      rd_addr_o     => rd_addr,
      rd_data_i     => rd_data
      );

    vga_regs_i : vga_regs
        generic map (
            C_DATA_WIDTH => C_DATA_WIDTH,
            C_ADDR_WIDTH => C_ADDR_WIDTH
        )
        port map (
            clk_i      => s_axi_aclk,
            resetn     => s_axi_aresetn,
            wr_valid_i => wr_valid,
            wr_addr_i  => wr_addr,
            wr_data_i  => wr_data,
            rd_valid_i => rd_valid,
            rd_addr_i  => rd_addr,
            rd_data_o  => rd_data,
            wr_x       => vga_wr_x,
            wr_y       => vga_wr_y,
            wr_data    => vga_wr_data,
            wr_cmd     => vga_wr_cmd
        );

end arch;
