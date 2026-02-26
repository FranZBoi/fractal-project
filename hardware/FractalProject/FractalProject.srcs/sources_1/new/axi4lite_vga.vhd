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
-- Author: Tom Andrivet <tom.andrivet@hes-so.ch>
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
    -- UART interface
    -- - TX
    uart_tx_valid_o : out std_logic;
    uart_tx_data_o  : out std_logic_vector(7 downto 0);
    uart_tx_busy_i  : in  std_logic;
    -- - RX
    uart_rx_valid_i : in  std_logic;
    uart_rx_data_i  : in  std_logic_vector(7 downto 0)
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

  signal wr_valid_o    : std_logic;
  signal wr_addr_o     : std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
  signal wr_data_o     : std_logic_vector((C_DATA_WIDTH - 1) downto 0);
  signal rd_valid_o    : std_logic;
  signal rd_addr_o     : std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
  signal rd_data_i     : std_logic_vector((C_DATA_WIDTH - 1) downto 0);

  ---------------------------------------------------------------------------------
  -- VGA registers
  ---------------------------------------------------------------------------------
  component vga_regs is
    generic (
      C_DATA_WIDTH : integer;
      C_ADDR_WIDTH : integer
      );
    port (
      clk_i      : in  std_logic;
      resetn     : in  std_logic;
      wr_valid_i : in  std_logic;
      wr_addr_i  : in  std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
      wr_data_i  : in  std_logic_vector((C_DATA_WIDTH - 1) downto 0);
      rd_valid_i : in  std_logic;
      rd_addr_i  : in  std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
      rd_data_o  : out std_logic_vector((C_DATA_WIDTH - 1) downto 0);
      tx_valid_o : out std_logic;
      tx_data_o  : out std_logic_vector(7 downto 0);
      tx_busy_i  : in  std_logic;
      rx_valid_i : in  std_logic;
      rx_data_i  : in  std_logic_vector(7 downto 0)
      );
  end component vga_regs;

  signal wr_valid_i : std_logic;
  signal wr_addr_i  : std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
  signal wr_data_i  : std_logic_vector((C_DATA_WIDTH - 1) downto 0);
  signal rd_valid_i : std_logic;
  signal rd_addr_i  : std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
  signal rd_data_o  : std_logic_vector((C_DATA_WIDTH - 1) downto 0);
  signal tx_valid_o : std_logic;
  signal tx_data_o  : std_logic_vector(7 downto 0);
  signal tx_busy_i  : std_logic;
  signal rx_valid_i : std_logic;
  signal rx_data_i  : std_logic_vector(7 downto 0);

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
      wr_valid_o    => wr_valid_o,
      wr_addr_o     => wr_addr_o,
      wr_data_o     => wr_data_o,
      rd_valid_o    => rd_valid_o,
      rd_addr_o     => rd_addr_o,
      rd_data_i     => rd_data_i
      );

    rd_data_i <= rd_data_o;

  ---------------------------------------------------------------------------------
  -- UART registers
  ---------------------------------------------------------------------------------
  vga_regs_i : vga_regs
    generic map (
      C_DATA_WIDTH => C_DATA_WIDTH,
      C_ADDR_WIDTH => C_ADDR_WIDTH
      )
    port map (
      clk_i      => s_axi_aclk,
      resetn     => s_axi_aresetn,
      wr_valid_i => wr_valid_i,
      wr_addr_i  => wr_addr_i,
      wr_data_i  => wr_data_i,
      rd_valid_i => rd_valid_i,
      rd_addr_i  => rd_addr_i,
      rd_data_o  => rd_data_o,
      tx_valid_o => tx_valid_o,
      tx_data_o  => tx_data_o,
      tx_busy_i  => tx_busy_i,
      rx_valid_i => rx_valid_i,
      rx_data_i  => rx_data_i
      );

  wr_valid_i <= wr_valid_o;
  wr_addr_i <= wr_addr_o;
  wr_data_i <= wr_data_o;
  rd_valid_i <= rd_valid_o;
  rd_addr_i <= rd_addr_o;

  -- Inputs
  tx_busy_i <= uart_tx_busy_i;
  rx_valid_i <= uart_rx_valid_i;
  rx_data_i <= uart_rx_data_i;
  -- Outputs
  uart_tx_valid_o <= tx_valid_o;
  uart_tx_data_o <= tx_data_o;

end arch;
