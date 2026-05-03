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
-- Module Name: tb_axi4lite_vga - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: Testbench of the framebuffer VGA controller
--
-- Last update: 2026-02-26
--
---------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library std;
use std.env.finish;

library sim_axi;
use sim_axi.sim_axi_rd_pkg.all;
use sim_axi.sim_axi_wr_pkg.all;

entity tb_vga_controller_axi is
end tb_vga_controller_axi;

architecture behavioral of tb_vga_controller_axi is

  constant C_S00_AXI_DATA_WIDTH    : integer := 32;
  constant C_S00_AXI_ADDR_WIDTH    : integer := 32;
  constant C_AXI_INTERN_ADDR_WIDTH : integer := 4;

  constant C_WIDTH  : integer := 4;
  constant C_HEIGHT : integer := 1;

  constant AXI_CLK_PERIOD : time := 10 ns;
  constant VGA_CLK_PERIOD : time := 32 ns;

  constant PIXEL0_ADDR : integer := 0;
  constant PIXEL1_ADDR : integer := 4;
  constant PIXEL2_ADDR : integer := 8;
  constant PIXEL3_ADDR : integer := 12;

  constant COLOR_BLACK  : std_logic_vector(31 downto 0) := X"00000000";
  constant COLOR_BLUE   : std_logic_vector(31 downto 0) := X"0000000F";
  constant COLOR_GREEN  : std_logic_vector(31 downto 0) := X"000000F0";
  constant COLOR_YELLOW : std_logic_vector(31 downto 0) := X"00000FF0";
  constant COLOR_WHITE  : std_logic_vector(31 downto 0) := X"00000FFF";
  constant COLOR_RED    : std_logic_vector(31 downto 0) := X"00000F00";

  component vga_controller is
    generic (
      WIDTH                 : integer := 640;
      HEIGHT                : integer := 480;
      AXI_INTERN_ADDR_WIDTH : integer := 21;
      C_S00_AXI_DATA_WIDTH  : integer := 32;
      C_S00_AXI_ADDR_WIDTH  : integer := 32
    );
    port (
      vga_clk         : in  std_logic;
      H_sync          : out std_logic;
      V_sync          : out std_logic;
      pixels          : out std_logic_vector(11 downto 0);
      s00_axi_aclk    : in  std_logic;
      s00_axi_aresetn : in  std_logic;
      s00_axi_awaddr  : in  std_logic_vector((C_S00_AXI_ADDR_WIDTH-1) downto 0);
      s00_axi_awprot  : in  std_logic_vector(2 downto 0);
      s00_axi_awvalid : in  std_logic;
      s00_axi_awready : out std_logic;
      s00_axi_wdata   : in  std_logic_vector(C_S00_AXI_DATA_WIDTH-1 downto 0);
      s00_axi_wstrb   : in  std_logic_vector((C_S00_AXI_DATA_WIDTH/8)-1 downto 0);
      s00_axi_wvalid  : in  std_logic;
      s00_axi_wready  : out std_logic;
      s00_axi_bresp   : out std_logic_vector(1 downto 0);
      s00_axi_bvalid  : out std_logic;
      s00_axi_bready  : in  std_logic;
      s00_axi_araddr  : in  std_logic_vector((C_S00_AXI_ADDR_WIDTH-1) downto 0);
      s00_axi_arprot  : in  std_logic_vector(2 downto 0);
      s00_axi_arvalid : in  std_logic;
      s00_axi_arready : out std_logic;
      s00_axi_rdata   : out std_logic_vector(C_S00_AXI_DATA_WIDTH-1 downto 0);
      s00_axi_rresp   : out std_logic_vector(1 downto 0);
      s00_axi_rvalid  : out std_logic;
      s00_axi_rready  : in  std_logic
    );
  end component;

  signal s_axi_aclk    : std_logic := '1';
  signal s_axi_aresetn : std_logic := '0';
  signal vga_clk         : std_logic := '1';

  signal H_sync : std_logic;
  signal V_sync : std_logic;
  signal pixels : std_logic_vector(11 downto 0);

  signal s_axi_awprot : std_logic_vector(2 downto 0) := (others => '0');
  signal s_axi_arprot : std_logic_vector(2 downto 0) := (others => '0');

  signal s_axi_wr_bus_in : axi4lite_wr_bus_in := (
    awready => '0',
    wready  => '0',
    bvalid  => '0',
    bresp   => (others => '0')
  );

  signal s_axi_wr_bus_out : axi4lite_wr_bus_out := (
    awvalid => '0',
    awaddr  => (others => '0'),
    wvalid  => '0',
    wstrb   => (others => '0'),
    wdata   => (others => '0'),
    bready  => '0'
  );

  signal s_axi_rd_bus_in : axi4lite_rd_bus_in := (
    arready => '0',
    rvalid  => '0',
    rdata   => (others => '0'),
    rresp   => (others => '0')
  );

  signal s_axi_rd_bus_out : axi4lite_rd_bus_out := (
    arvalid => '0',
    araddr  => (others => '0'),
    rready  => '0'
  );

  signal frame_count         : integer := 0;
  signal hsync_toggle_count  : integer := 0;
  signal vsync_toggle_count  : integer := 0;
  signal last_frame_nonzero  : integer := 0;
  signal last_frame_red      : integer := 0;
  signal last_frame_green    : integer := 0;
  signal last_frame_blue     : integer := 0;
  signal last_frame_white    : integer := 0;
  signal last_frame_yellow   : integer := 0;

begin

  dut : vga_controller
    generic map (
      WIDTH                 => C_WIDTH,
      HEIGHT                => C_HEIGHT,
      AXI_INTERN_ADDR_WIDTH => C_AXI_INTERN_ADDR_WIDTH,
      C_S00_AXI_DATA_WIDTH  => C_S00_AXI_DATA_WIDTH,
      C_S00_AXI_ADDR_WIDTH  => C_S00_AXI_ADDR_WIDTH
    )
    port map (
      vga_clk         => vga_clk,
      H_sync          => H_sync,
      V_sync          => V_sync,
      pixels          => pixels,
      s00_axi_aclk    => s_axi_aclk,
      s00_axi_aresetn => s_axi_aresetn,
      s00_axi_awaddr  => s_axi_wr_bus_out.awaddr(C_S00_AXI_ADDR_WIDTH-1 downto 0),
      s00_axi_awprot  => s_axi_awprot,
      s00_axi_awvalid => s_axi_wr_bus_out.awvalid,
      s00_axi_awready => s_axi_wr_bus_in.awready,
      s00_axi_wdata   => s_axi_wr_bus_out.wdata,
      s00_axi_wstrb   => s_axi_wr_bus_out.wstrb,
      s00_axi_wvalid  => s_axi_wr_bus_out.wvalid,
      s00_axi_wready  => s_axi_wr_bus_in.wready,
      s00_axi_bresp   => s_axi_wr_bus_in.bresp,
      s00_axi_bvalid  => s_axi_wr_bus_in.bvalid,
      s00_axi_bready  => s_axi_wr_bus_out.bready,

      s00_axi_araddr  => s_axi_rd_bus_out.araddr(C_S00_AXI_ADDR_WIDTH-1 downto 0),
      s00_axi_arprot  => s_axi_arprot,
      s00_axi_arvalid => s_axi_rd_bus_out.arvalid,
      s00_axi_arready => s_axi_rd_bus_in.arready,
      s00_axi_rdata   => s_axi_rd_bus_in.rdata,
      s00_axi_rresp   => s_axi_rd_bus_in.rresp,
      s00_axi_rvalid  => s_axi_rd_bus_in.rvalid,
      s00_axi_rready  => s_axi_rd_bus_out.rready
    );

  s_axi_aclk <= not s_axi_aclk after AXI_CLK_PERIOD / 2;
  vga_clk <= not vga_clk after VGA_CLK_PERIOD / 2;

  frame_monitor_proc: process(vga_clk)
    variable cur_nonzero : integer := 0;
    variable cur_red     : integer := 0;
    variable cur_green   : integer := 0;
    variable cur_blue    : integer := 0;
    variable cur_white   : integer := 0;
    variable cur_yellow  : integer := 0;
    variable prev_hsync  : std_logic := '1';
    variable prev_vsync  : std_logic := '1';
  begin
    if rising_edge(vga_clk) then
      if H_sync /= prev_hsync then
        hsync_toggle_count <= hsync_toggle_count + 1;
      end if;

      if V_sync /= prev_vsync then
        vsync_toggle_count <= vsync_toggle_count + 1;
      end if;

      if prev_vsync = '1' and V_sync = '0' then
        frame_count        <= frame_count + 1;
        last_frame_nonzero <= cur_nonzero;
        last_frame_red     <= cur_red;
        last_frame_green   <= cur_green;
        last_frame_blue    <= cur_blue;
        last_frame_white   <= cur_white;
        last_frame_yellow  <= cur_yellow;

        cur_nonzero := 0;
        cur_red     := 0;
        cur_green   := 0;
        cur_blue    := 0;
        cur_white   := 0;
        cur_yellow  := 0;
      end if;

      if pixels /= X"000" then
        cur_nonzero := cur_nonzero + 1;
      end if;

      case pixels is
        when X"F00" => cur_red    := cur_red + 1;
        when X"0F0" => cur_green  := cur_green + 1;
        when X"00F" => cur_blue   := cur_blue + 1;
        when X"FFF" => cur_white  := cur_white + 1;
        when X"FF0" => cur_yellow := cur_yellow + 1;
        when others  => null;
      end case;

      prev_hsync := H_sync;
      prev_vsync := V_sync;
    end if;
  end process;

  stim_proc : process
    variable start_frame : integer;
  begin
    s_axi_aresetn <= '0';
    wait for 10 * AXI_CLK_PERIOD;
    s_axi_aresetn <= '1';
    wait for 6 * AXI_CLK_PERIOD;

    -- Wait a few complete VGA frames
    wait until frame_count >= 3;

    assert hsync_toggle_count > 0
      report "H_sync never toggled"
      severity failure;
    assert vsync_toggle_count > 0
      report "V_sync never toggled"
      severity failure;

    assert last_frame_nonzero = 4
      report "Unexpected number of visible non-zero pixels in baseline frame"
      severity failure;
    assert last_frame_red = 4
      report "Baseline frame should show 4 red pixels"
      severity failure;
    assert last_frame_green = 0 and last_frame_blue = 0 and
           last_frame_white = 0 and last_frame_yellow = 0
      report "Baseline frame contains unexpected colors"
      severity failure;

    -- Test 1: Write three pixels through AXI
    report "Test 1: AXI writes PIX0=GREEN, PIX1=BLUE, PIX2=WHITE" severity note;

    wait until rising_edge(s_axi_aclk);
    axi4lite_write(PIXEL0_ADDR, COLOR_GREEN, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for 2 * AXI_CLK_PERIOD;
    wait until rising_edge(s_axi_aclk);
    axi4lite_write(PIXEL1_ADDR, COLOR_BLUE,  s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for 2 * AXI_CLK_PERIOD;
    wait until rising_edge(s_axi_aclk);
    axi4lite_write(PIXEL2_ADDR, COLOR_WHITE, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for 4 * AXI_CLK_PERIOD;

    start_frame := frame_count;
    wait until frame_count >= start_frame + 2;

    assert last_frame_nonzero = 4
      report "Test 1: expected 4 visible non-zero pixels"
      severity failure;
    assert last_frame_green = 2
      report "Test 1: expected green count = 2"
      severity failure;
    assert last_frame_blue = 1
      report "Test 1: expected blue count = 1"
      severity failure;
    assert last_frame_white = 1
      report "Test 1: expected white count = 1"
      severity failure;
    assert last_frame_red = 0 and last_frame_yellow = 0
      report "Test 1: unexpected extra colors in visible frame"
      severity failure;

    -- Test 2: overwrite PIX0 and PIX2
    report "Test 2: overwrite PIX0=YELLOW, PIX2=BLACK" severity note;
    
    wait until rising_edge(s_axi_aclk);
    axi4lite_write(PIXEL0_ADDR, COLOR_YELLOW, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for 2 * AXI_CLK_PERIOD;
    wait until rising_edge(s_axi_aclk);
    axi4lite_write(PIXEL2_ADDR, COLOR_BLACK,  s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for 4 * AXI_CLK_PERIOD;

    start_frame := frame_count;
    wait until frame_count >= start_frame + 2;

    assert last_frame_nonzero = 3
      report "Test 2: expected 3 visible non-zero pixels"
      severity failure;
    assert last_frame_yellow = 2
      report "Test 2: expected yellow count = 2"
      severity failure;
    assert last_frame_blue = 1
      report "Test 2: expected blue count = 1"
      severity failure;
    assert last_frame_red = 0 and last_frame_green = 0 and last_frame_white = 0
      report "Test 2: unexpected extra colors in visible frame"
      severity failure;

    report "--- FINISHED ---" severity note;
    finish;
  end process;

end behavioral;