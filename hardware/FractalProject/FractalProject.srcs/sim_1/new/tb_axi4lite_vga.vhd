library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library std;
use std.env.finish;

library sim_axi;
use sim_axi.sim_axi_wr_pkg.ALL;
use sim_axi.sim_axi_rd_pkg.ALL;

entity tb_axi4lite_vga is
end tb_axi4lite_vga;

architecture Behavioral of tb_axi4lite_vga is

	component axi4lite_vga is
		generic (
			C_AXI_DATA_WIDTH : integer := 32;
			C_AXI_ADDR_WIDTH : integer := 32;
			C_DATA_WIDTH     : integer := 32;
			C_ADDR_WIDTH     : integer := 4
		);
		port (
			s_axi_aclk      : in  std_logic;
			s_axi_aresetn   : in  std_logic;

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

			s_axi_araddr    : in  std_logic_vector(C_AXI_ADDR_WIDTH-1 downto 0);
			s_axi_arvalid   : in  std_logic;
			s_axi_arready   : out std_logic;

			s_axi_rdata     : out std_logic_vector(C_AXI_DATA_WIDTH-1 downto 0);
			s_axi_rresp     : out std_logic_vector(1 downto 0);
			s_axi_rvalid    : out std_logic;
			s_axi_rready    : in  std_logic;

			uart_tx_valid_o : out std_logic;
			uart_tx_data_o  : out std_logic_vector(7 downto 0);
			uart_tx_busy_i  : in  std_logic;

			uart_rx_valid_i : in  std_logic;
			uart_rx_data_i  : in  std_logic_vector(7 downto 0)
		);
	end component;

	constant C_DATA_WIDTH     : integer := 32;
	constant C_ADDR_WIDTH     : integer := 4;
	constant C_AXI_DATA_WIDTH : integer := 32;
	constant C_AXI_ADDR_WIDTH : integer := 32;

	constant CLK_PERIOD : time := 10 ns;

	signal clk_i  : std_logic := '0';
	signal resetn : std_logic := '0';

	signal axi_write_in  : axi4lite_wr_bus_in := (
		awready => '0',
		wready  => '0',
		bvalid  => '0',
		bresp   => (others => '0')
	);

	signal axi_write_out : axi4lite_wr_bus_out := (
		awvalid => '0',
		awaddr  => (others => '0'),
		wvalid  => '0',
		wstrb   => (others => '0'),
		wdata   => (others => '0'),
		bready  => '0'
	);

	signal axi_read_in   : axi4lite_rd_bus_in := (
		arready => '0',
		rvalid  => '0',
		rdata   => (others => '0'),
		rresp   => (others => '0')
	);

	signal axi_read_out  : axi4lite_rd_bus_out := (
		arvalid => '0',
		araddr  => (others => '0'),
		rready  => '0'
	);

	constant ADDR_COMMAND : integer := 0;
	constant ADDR_DATA_TX : integer := 4;
	constant ADDR_DATA_RX : integer := 8;
	constant ADDR_STATUS  : integer := 12;

	constant CMD_SEND_DATA : std_logic_vector(C_DATA_WIDTH-1 downto 0) := std_logic_vector(to_unsigned(1, C_DATA_WIDTH));

	signal uart_tx_valid_o : std_logic := '0';
	signal uart_tx_data_o  : std_logic_vector(7 downto 0) := (others => '0');
	signal uart_tx_busy_i  : std_logic := '0';

	signal uart_rx_valid_i : std_logic := '0';
	signal uart_rx_data_i  : std_logic_vector(7 downto 0) := (others => '0');

	signal rd_data : std_logic_vector(31 downto 0) := (others => '0');
begin
	clk_proc : process
	begin
        clk_i <= '1';
        wait for CLK_PERIOD/2;
        clk_i <= '0';
        wait for CLK_PERIOD/2;
	end process;

	reset_proc: process
	begin
		resetn <= '0';
		wait for 3 * CLK_PERIOD;
		resetn <= '1';
		wait;
	end process;
	
	stim_proc: process
	begin
		wait until resetn = '1';
		wait for 10 * CLK_PERIOD;

		-- Status check
		uart_tx_busy_i <= '0';
		wait for CLK_PERIOD;

		axi4lite_read(ADDR_STATUS, rd_data, axi_read_in, axi_read_out);

		wait for CLK_PERIOD;
		
		assert rd_data(0) = '0'
			report "STATUS bit0 should be 0 when uart_tx_busy_i=0"
			severity error;

		assert rd_data(1) = '0'
			report "STATUS bit1 (new_rx) should be 0 after reset"
			severity error;

		uart_tx_busy_i <= '1';
		
		wait for CLK_PERIOD;

		axi4lite_read(ADDR_STATUS, rd_data, axi_read_in, axi_read_out);

		wait for CLK_PERIOD;
		
		assert rd_data(0) = '1'
			report "STATUS bit0 should be 1 when uart_tx_busy_i=1"
			severity error;

		-- Write DATA_TX to check uart_tx_data_o
		axi4lite_write(ADDR_DATA_TX, x"000000A5", axi_write_in, axi_write_out);
		
		wait for CLK_PERIOD;

		assert uart_tx_data_o = x"A5"
			report "uart_tx_data_o should be 0xA5 after writing DATA_TX=0xa5"
			severity error;

		-- Receive
		uart_tx_busy_i <= '0';
		wait for CLK_PERIOD;

		uart_rx_data_i <= x"3C";
		uart_rx_valid_i <= '1';
		wait for CLK_PERIOD;
		uart_rx_valid_i <= '0';
		uart_rx_data_i <= (others => '0');

		axi4lite_read(ADDR_STATUS, rd_data, axi_read_in, axi_read_out);
		
		assert rd_data(1) = '1'
			report "STATUS bit1 should be 1 after uart_rx_valid_i"
			severity error;

		axi4lite_read(ADDR_DATA_RX, rd_data, axi_read_in, axi_read_out);
		
		assert rd_data(7 downto 0) = x"3C"
			report "DATA_RX should be 0x3C after uart_rx_valid_i"
			severity error;

		axi4lite_read(ADDR_STATUS, rd_data, axi_read_in, axi_read_out);
		
		assert rd_data(1) = '0'
			report "STATUS bit1 should clear after reading DATA_RX"
			severity error;

		report "-- Simulation completed successfully --" severity note;
		finish;
	end process;

	dut : axi4lite_uart
		generic map(
			C_AXI_DATA_WIDTH => C_AXI_DATA_WIDTH,
			C_AXI_ADDR_WIDTH => C_AXI_ADDR_WIDTH,
			C_DATA_WIDTH     => C_DATA_WIDTH,
			C_ADDR_WIDTH     => C_ADDR_WIDTH
		)
		port map(
			s_axi_aclk      => clk_i,
			s_axi_aresetn   => resetn,

			s_axi_awaddr    => axi_write_out.awaddr,
			s_axi_awvalid   => axi_write_out.awvalid,
			s_axi_awready   => axi_write_in.awready,

			s_axi_wdata     => axi_write_out.wdata,
			s_axi_wstrb     => axi_write_out.wstrb,
			s_axi_wvalid    => axi_write_out.wvalid,
			s_axi_wready    => axi_write_in.wready,

			s_axi_bresp     => axi_write_in.bresp,
			s_axi_bvalid    => axi_write_in.bvalid,
			s_axi_bready    => axi_write_out.bready,

			s_axi_araddr    => axi_read_out.araddr,
			s_axi_arvalid   => axi_read_out.arvalid,
			s_axi_arready   => axi_read_in.arready,

			s_axi_rdata     => axi_read_in.rdata,
			s_axi_rresp     => axi_read_in.rresp,
			s_axi_rvalid    => axi_read_in.rvalid,
			s_axi_rready    => axi_read_out.rready,

			uart_tx_valid_o => uart_tx_valid_o,
			uart_tx_data_o  => uart_tx_data_o,
			uart_tx_busy_i  => uart_tx_busy_i,

			uart_rx_valid_i => uart_rx_valid_i,
			uart_rx_data_i  => uart_rx_data_i
		);

end architecture;