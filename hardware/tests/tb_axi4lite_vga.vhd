library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library std;
use std.env.finish;

library sim_axi;
use sim_axi.sim_axi_rd_pkg.all;
use sim_axi.sim_axi_wr_pkg.all;

entity tb_axi4lite_vga is
end tb_axi4lite_vga;

architecture behavioral of tb_axi4lite_vga is

  constant C_AXI_DATA_WIDTH : integer := 32;
  constant C_AXI_ADDR_WIDTH : integer := 32;
  constant C_DATA_WIDTH     : integer := 32;
  constant C_ADDR_WIDTH     : integer := 4;

  component axi4lite_vga is
    generic (
      C_AXI_DATA_WIDTH : integer := 32;
      C_AXI_ADDR_WIDTH : integer := 32;
      C_DATA_WIDTH     : integer := 32;
      C_ADDR_WIDTH     : integer := 4
    );
    port (
      s_axi_aclk    : in  std_logic;
      s_axi_aresetn : in  std_logic;
      s_axi_awaddr  : in  std_logic_vector(C_AXI_ADDR_WIDTH-1 downto 0);
      s_axi_awvalid : in  std_logic;
      s_axi_awready : out std_logic;
      s_axi_wdata   : in  std_logic_vector(C_AXI_DATA_WIDTH-1 downto 0);
      s_axi_wstrb   : in  std_logic_vector((C_AXI_DATA_WIDTH/8)-1 downto 0);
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
      vga_wr_x      : out std_logic_vector(8 downto 0);
      vga_wr_y      : out std_logic_vector(8 downto 0);
      vga_wr_data   : out std_logic_vector(11 downto 0);
      vga_wr_cmd    : out std_logic
    );
  end component;

  signal s_axi_aclk    : std_logic := '1';
  signal s_axi_aresetn : std_logic := '0';

  constant s_axi_aclk_period : time := 10 ns;

  -- AXI register map
  constant X_BASEADDR    : integer := 0;
  constant Y_BASEADDR    : integer := 4;
  constant DATA_BASEADDR : integer := 8;
  constant CMD_BASEADDR  : integer := 12;

  constant C_SEND_CMD : std_logic_vector(31 downto 0) := X"00000001";

  -- Test values
  constant C_TEST_X0    : std_logic_vector(31 downto 0) := X"0000000A"; -- 10
  constant C_TEST_Y0    : std_logic_vector(31 downto 0) := X"00000014"; -- 20
  constant C_TEST_DATA0 : std_logic_vector(31 downto 0) := X"00000F00"; -- red

  constant C_TEST_X1    : std_logic_vector(31 downto 0) := X"00000000"; -- 0
  constant C_TEST_Y1    : std_logic_vector(31 downto 0) := X"00000000"; -- 0
  constant C_TEST_DATA1 : std_logic_vector(31 downto 0) := X"000000F0"; -- green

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

  -- Read data
  signal rd_data : std_logic_vector(C_AXI_DATA_WIDTH-1 downto 0) := (others => '0');

  -- VGA outputs
  signal vga_wr_x    : std_logic_vector(8 downto 0);
  signal vga_wr_y    : std_logic_vector(8 downto 0);
  signal vga_wr_data : std_logic_vector(11 downto 0);
  signal vga_wr_cmd  : std_logic;

  -- Pulse monitor for vga_wr_cmd
  signal vga_cmd_pulse_count : integer := 0;

begin

  dut : axi4lite_vga
    generic map (
      C_AXI_DATA_WIDTH => C_AXI_DATA_WIDTH,
      C_AXI_ADDR_WIDTH => C_AXI_ADDR_WIDTH,
      C_DATA_WIDTH     => C_DATA_WIDTH,
      C_ADDR_WIDTH     => C_ADDR_WIDTH
    )
    port map (
      s_axi_aclk    => s_axi_aclk,
      s_axi_aresetn => s_axi_aresetn,

      s_axi_awaddr  => s_axi_wr_bus_out.awaddr(C_AXI_ADDR_WIDTH-1 downto 0),
      s_axi_awvalid => s_axi_wr_bus_out.awvalid,
      s_axi_awready => s_axi_wr_bus_in.awready,
      s_axi_wdata   => s_axi_wr_bus_out.wdata,
      s_axi_wstrb   => s_axi_wr_bus_out.wstrb,
      s_axi_wvalid  => s_axi_wr_bus_out.wvalid,
      s_axi_wready  => s_axi_wr_bus_in.wready,
      s_axi_bresp   => s_axi_wr_bus_in.bresp,
      s_axi_bvalid  => s_axi_wr_bus_in.bvalid,
      s_axi_bready  => s_axi_wr_bus_out.bready,

      s_axi_araddr  => s_axi_rd_bus_out.araddr(C_AXI_ADDR_WIDTH-1 downto 0),
      s_axi_arvalid => s_axi_rd_bus_out.arvalid,
      s_axi_arready => s_axi_rd_bus_in.arready,
      s_axi_rdata   => s_axi_rd_bus_in.rdata,
      s_axi_rresp   => s_axi_rd_bus_in.rresp,
      s_axi_rvalid  => s_axi_rd_bus_in.rvalid,
      s_axi_rready  => s_axi_rd_bus_out.rready,

      vga_wr_x      => vga_wr_x,
      vga_wr_y      => vga_wr_y,
      vga_wr_data   => vga_wr_data,
      vga_wr_cmd    => vga_wr_cmd
    );

  -- Same clock style as tb_axi4lite_uart
  s_axi_aclk <= not s_axi_aclk after s_axi_aclk_period / 2;

  -- Capture command pulses robustly
  cmd_pulse_mon_proc : process(s_axi_aclk, s_axi_aresetn)
  begin
    if s_axi_aresetn = '0' then
      vga_cmd_pulse_count <= 0;
    elsif rising_edge(s_axi_aclk) then
      if vga_wr_cmd = '1' then
        vga_cmd_pulse_count <= vga_cmd_pulse_count + 1;
      end if;
    end if;
  end process;

  waveform_proc : process
    variable cmd_count_ref : integer := 0;
  begin
    -- Hold reset
    s_axi_aresetn <= '0';
    wait for s_axi_aclk_period * 10;
    s_axi_aresetn <= '1';
    wait for s_axi_aclk_period * 4;

    --------------------------------------------------------------------------
    -- Test 1 : write pixel red at (10,20)
    --------------------------------------------------------------------------
    report "Write X register = 10" severity note;
    axi4lite_write(X_BASEADDR, C_TEST_X0, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for s_axi_aclk_period * 4;
    assert vga_wr_x = std_logic_vector(to_unsigned(10, 9))
      report "# Error writing X register"
      severity failure;
    assert vga_cmd_pulse_count = cmd_count_ref
      report "# Error: vga_wr_cmd pulsed while writing X register"
      severity failure;

    report "Write Y register = 20" severity note;
    axi4lite_write(Y_BASEADDR, C_TEST_Y0, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for s_axi_aclk_period * 4;
    assert vga_wr_y = std_logic_vector(to_unsigned(20, 9))
      report "# Error writing Y register"
      severity failure;
    assert vga_cmd_pulse_count = cmd_count_ref
      report "# Error: vga_wr_cmd pulsed while writing Y register"
      severity failure;

    report "Write DATA register = 0xF00" severity note;
    axi4lite_write(DATA_BASEADDR, C_TEST_DATA0, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for s_axi_aclk_period * 4;
    assert vga_wr_data = X"F00"
      report "# Error writing DATA register"
      severity failure;
    assert vga_cmd_pulse_count = cmd_count_ref
      report "# Error: vga_wr_cmd pulsed while writing DATA register"
      severity failure;

    report "Read back X register" severity note;
    axi4lite_read(X_BASEADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
    assert rd_data(8 downto 0) = std_logic_vector(to_unsigned(10, 9))
      report "# Error reading X register"
      severity failure;
    wait for s_axi_aclk_period * 4;

    report "Read back Y register" severity note;
    axi4lite_read(Y_BASEADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
    assert rd_data(8 downto 0) = std_logic_vector(to_unsigned(20, 9))
      report "# Error reading Y register"
      severity failure;
    wait for s_axi_aclk_period * 4;

    report "Read back DATA register" severity note;
    axi4lite_read(DATA_BASEADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
    assert rd_data(11 downto 0) = X"F00"
      report "# Error reading DATA register"
      severity failure;
    wait for s_axi_aclk_period * 4;

    report "Write CMD register to send pixel" severity note;
    axi4lite_write(CMD_BASEADDR, C_SEND_CMD, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for s_axi_aclk_period * 4;
    cmd_count_ref := cmd_count_ref + 1;
    assert vga_cmd_pulse_count = cmd_count_ref
      report "# Error: no vga_wr_cmd pulse after CMD write"
      severity failure;

    -- Outputs must still hold last written values
    assert vga_wr_x = std_logic_vector(to_unsigned(10, 9))
      report "# Error: X output changed unexpectedly after CMD"
      severity failure;
    assert vga_wr_y = std_logic_vector(to_unsigned(20, 9))
      report "# Error: Y output changed unexpectedly after CMD"
      severity failure;
    assert vga_wr_data = X"F00"
      report "# Error: DATA output changed unexpectedly after CMD"
      severity failure;

    --------------------------------------------------------------------------
    -- Test 2 : write pixel green at (0,0)
    --------------------------------------------------------------------------
    report "Write X register = 0" severity note;
    axi4lite_write(X_BASEADDR, C_TEST_X1, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for s_axi_aclk_period * 4;
    assert vga_wr_x = std_logic_vector(to_unsigned(0, 9))
      report "# Error writing X register (test 2)"
      severity failure;

    report "Write Y register = 0" severity note;
    axi4lite_write(Y_BASEADDR, C_TEST_Y1, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for s_axi_aclk_period * 4;
    assert vga_wr_y = std_logic_vector(to_unsigned(0, 9))
      report "# Error writing Y register (test 2)"
      severity failure;

    report "Write DATA register = 0x0F0" severity note;
    axi4lite_write(DATA_BASEADDR, C_TEST_DATA1, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for s_axi_aclk_period * 4;
    assert vga_wr_data = X"0F0"
      report "# Error writing DATA register (test 2)"
      severity failure;

    report "Write CMD register to send second pixel" severity note;
    axi4lite_write(CMD_BASEADDR, C_SEND_CMD, s_axi_wr_bus_in, s_axi_wr_bus_out);
    wait for s_axi_aclk_period * 4;
    cmd_count_ref := cmd_count_ref + 1;
    assert vga_cmd_pulse_count = cmd_count_ref
      report "# Error: no vga_wr_cmd pulse after second CMD write"
      severity failure;

    report "Read back X register (test 2)" severity note;
    axi4lite_read(X_BASEADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
    assert rd_data(8 downto 0) = std_logic_vector(to_unsigned(0, 9))
      report "# Error reading X register (test 2)"
      severity failure;
    wait for s_axi_aclk_period * 4;

    report "Read back Y register (test 2)" severity note;
    axi4lite_read(Y_BASEADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
    assert rd_data(8 downto 0) = std_logic_vector(to_unsigned(0, 9))
      report "# Error reading Y register (test 2)"
      severity failure;
    wait for s_axi_aclk_period * 4;

    report "Read back DATA register (test 2)" severity note;
    axi4lite_read(DATA_BASEADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
    assert rd_data(11 downto 0) = X"0F0"
      report "# Error reading DATA register (test 2)"
      severity failure;
    wait for s_axi_aclk_period * 4;

    report "-- Simulation VGA completed successfully --" severity note;
    finish;
  end process waveform_proc;

end behavioral;