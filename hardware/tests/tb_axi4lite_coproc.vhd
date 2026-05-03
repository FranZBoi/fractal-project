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
-- Module Name: tb_axi4lite_coproc - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: testbench for the high level fractal_coprocessor
--
-- Last update: 2026-05-03
--
---------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library std;
use std.textio.all;
use std.env.finish;

library sim_axi;
use sim_axi.sim_axi_rd_pkg.all;
use sim_axi.sim_axi_wr_pkg.all;

entity tb_axi4lite_fractal is
end tb_axi4lite_fractal;

architecture behavioral of tb_axi4lite_fractal is

  constant C_S00_AXI_DATA_WIDTH : integer := 32;
  constant C_S00_AXI_ADDR_WIDTH : integer := 32;
  constant C_AXI_INTERN_ADDR_WIDTH : integer := 5;
  constant C_CALC_Q_FRAC : integer := 29;
  constant C_CALC_INTERNAL_FRAC : integer := 40;
  constant C_CALC_EXTENDED_WIDTH : integer := 64;

  constant CLK_PERIOD : time := 10 ns;

  constant REG_X_ADDR : integer := 0;
  constant REG_Y_ADDR : integer := 4;
  constant REG_ITER_ADDR : integer := 8;
  constant REG_RESULT_ADDR : integer := 12;
  constant REG_STATUS_ADDR : integer := 16;
  constant REG_COMMAND_ADDR : integer := 20;
  constant REG_COLOR_ADDR : integer := 24;

  -- COMMAND bits
  constant CMD_START : std_logic_vector(31 downto 0) := X"00000001";
  constant CMD_IRQ_ENABLE : std_logic_vector(31 downto 0) := X"00000002";
  constant CMD_CLEAR_DONE : std_logic_vector(31 downto 0) := X"00000004";
  constant CMD_START_IRQ : std_logic_vector(31 downto 0) := X"00000003";
  constant CMD_CLEAR_KEEPIRQ: std_logic_vector(31 downto 0) := X"00000006";

  -- STATUS bits
  constant STATUS_BUSY_BIT : natural := 0;
  constant STATUS_DONE_BIT : natural := 1;
  constant STATUS_IRQ_PENDING_BIT : natural := 2;
  constant STATUS_IRQ_ENABLE_BIT : natural := 3;

  component fractal_coprocessor is
    generic (
      AXI_INTERN_ADDR_WIDTH : integer := 5;
      CALC_Q_FRAC : integer := 29;
      CALC_INTERNAL_Q_FRAC : integer := 40;
      C_S00_AXI_DATA_WIDTH : integer := 32;
      C_S00_AXI_ADDR_WIDTH : integer := 32
    );
    port (
      irq             : out std_logic;
      s00_axi_aclk    : in  std_logic;
      s00_axi_aresetn : in  std_logic;
      s00_axi_awaddr  : in  std_logic_vector(C_S00_AXI_ADDR_WIDTH-1 downto 0);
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
      s00_axi_araddr  : in  std_logic_vector(C_S00_AXI_ADDR_WIDTH-1 downto 0);
      s00_axi_arprot  : in  std_logic_vector(2 downto 0);
      s00_axi_arvalid : in  std_logic;
      s00_axi_arready : out std_logic;
      s00_axi_rdata   : out std_logic_vector(C_S00_AXI_DATA_WIDTH-1 downto 0);
      s00_axi_rresp   : out std_logic_vector(1 downto 0);
      s00_axi_rvalid  : out std_logic;
      s00_axi_rready  : in  std_logic
    );
  end component;

  signal clk : std_logic := '1';
  signal resetn : std_logic := '0';

  signal irq : std_logic;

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

  signal rd_data : std_logic_vector(31 downto 0) := (others => '0');

begin

  dut : fractal_coprocessor
    generic map (
      AXI_INTERN_ADDR_WIDTH => C_AXI_INTERN_ADDR_WIDTH,
      CALC_Q_FRAC => C_CALC_Q_FRAC,
      CALC_INTERNAL_Q_FRAC  => C_CALC_INTERNAL_FRAC,
      C_S00_AXI_DATA_WIDTH  => C_S00_AXI_DATA_WIDTH,
      C_S00_AXI_ADDR_WIDTH  => C_S00_AXI_ADDR_WIDTH
    )
    port map (
      irq             => irq,
      s00_axi_aclk    => clk,
      s00_axi_aresetn => resetn,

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

  clk <= not clk after CLK_PERIOD / 2;

  stim_proc : process
    file fd : text;
    variable v_line: line;
    constant file_name: string := "fractal_vectors_colors.txt";

    variable v_x: integer;
    variable v_y: integer;
    variable v_iter: integer;
    variable v_res: integer;
    variable v_char: character;
    variable v_color_str : string(1 to 3);
    variable v_color_expected : std_logic_vector(11 downto 0);

    function hex_char_to_slv(c : character) return std_logic_vector is
    begin
        case c is
            when '0' => return "0000"; when '1' => return "0001";
            when '2' => return "0010"; when '3' => return "0011";
            when '4' => return "0100"; when '5' => return "0101";
            when '6' => return "0110"; when '7' => return "0111";
            when '8' => return "1000"; when '9' => return "1001";
            when 'A'|'a' => return "1010"; when 'B'|'b' => return "1011";
            when 'C'|'c' => return "1100"; when 'D'|'d' => return "1101";
            when 'E'|'e' => return "1110"; when 'F'|'f' => return "1111";
            when others  => return "0000";
        end case;
    end function;

    variable pass_count: integer := 0;
    variable fail_count: integer := 0;
    variable vec_index: integer := 0;
    variable vector_ok: boolean;
    variable irq_seen: boolean;
  begin
    resetn <= '0';
    wait for 10 * CLK_PERIOD;
    resetn <= '1';
    wait for 6 * CLK_PERIOD;

    -- Check reset values
    assert irq = '0'
      report "IRQ should be low after reset"
      severity failure;

    axi4lite_read(REG_STATUS_ADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
    wait for CLK_PERIOD;
    assert rd_data = X"00000000"
      report "STATUS should be 0 after reset"
      severity failure;

    axi4lite_read(REG_RESULT_ADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
    wait for CLK_PERIOD;
    assert rd_data = X"00000000"
      report "RESULT should be 0 after reset"
      severity failure;

    -- Get test vectors
    file_open(fd, file_name, READ_MODE);

    while not endfile(fd) loop
      readline(fd, v_line);

      -- Ignore empty lines and comments
      next when v_line'length = 0;
      next when v_line(v_line'left) = '#';

        -- Parse CSV: x, y, iter, result, color
        read(v_line, v_x);    read(v_line, v_char);
        read(v_line, v_y);    read(v_line, v_char);
        read(v_line, v_iter); read(v_line, v_char);
        read(v_line, v_res);  read(v_line, v_char);
        
        -- Get color
        read(v_line, v_char);
        read(v_line, v_color_str);
        v_color_expected := hex_char_to_slv(v_color_str(1)) &
                            hex_char_to_slv(v_color_str(2)) &
                            hex_char_to_slv(v_color_str(3));

      vec_index := vec_index + 1;
      vector_ok := true;
      irq_seen := false;

      --report "[VECTOR " & integer'image(vec_index)
      --    & "] x=" & integer'image(v_x)
      --    & " y=" & integer'image(v_y)
      --    & " iter=" & integer'image(v_iter)
      --    & " expected=" & integer'image(v_res)
      --  severity note;

      -- Write current values to AXI
      axi4lite_write(REG_X_ADDR, std_logic_vector(to_signed(v_x, 32)), s_axi_wr_bus_in, s_axi_wr_bus_out);
      axi4lite_write(REG_Y_ADDR, std_logic_vector(to_signed(v_y, 32)), s_axi_wr_bus_in, s_axi_wr_bus_out);
      axi4lite_write(REG_ITER_ADDR, std_logic_vector(to_unsigned(v_iter, 32)), s_axi_wr_bus_in, s_axi_wr_bus_out);
      wait for 2 * CLK_PERIOD;

      axi4lite_read(REG_X_ADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
      wait for CLK_PERIOD;
      if rd_data /= std_logic_vector(to_signed(v_x, 32)) then
        report "[FAIL] X readback mismatch on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      axi4lite_read(REG_Y_ADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
      wait for CLK_PERIOD;
      if rd_data /= std_logic_vector(to_signed(v_y, 32)) then
        report "[FAIL] Y readback mismatch on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      axi4lite_read(REG_ITER_ADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
      wait for CLK_PERIOD;
      if rd_data /= std_logic_vector(to_unsigned(v_iter, 32)) then
        report "[FAIL] ITER readback mismatch on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      -- Start computation
      axi4lite_write(REG_COMMAND_ADDR, CMD_START_IRQ, s_axi_wr_bus_in, s_axi_wr_bus_out);
      wait for CLK_PERIOD;

      -- Wait for irq
      wait until rising_edge(clk) and irq = '1';

      -- Check status
      axi4lite_read(REG_STATUS_ADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
      wait for CLK_PERIOD;

      if rd_data(STATUS_BUSY_BIT) /= '0' then
        report "[FAIL] STATUS.busy should be 0 after IRQ on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      if rd_data(STATUS_DONE_BIT) /= '1' then
        report "[FAIL] STATUS.done should be 1 after IRQ on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      if rd_data(STATUS_IRQ_PENDING_BIT) /= '1' then
        report "[FAIL] STATUS.irq_pending should be 1 after IRQ on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      if rd_data(STATUS_IRQ_ENABLE_BIT) /= '1' then
        report "[FAIL] STATUS.irq_enable should be 1 after IRQ on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      if irq /= '1' then
        report "[FAIL] IRQ should be high when STATUS.irq_pending=1 and irq_enable=1 on vector "
               & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      -- Check result
      axi4lite_read(REG_RESULT_ADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
      wait for CLK_PERIOD;

      if rd_data /= std_logic_vector(to_unsigned(v_res, 32)) then
        report "[FAIL] RESULT mismatch on vector " & integer'image(vec_index)
             & " expected=" & integer'image(v_res)
             & " got=" & integer'image(to_integer(unsigned(rd_data)))
          severity error;
        vector_ok := false;
      end if;
      
      -- Check color
      axi4lite_read(REG_COLOR_ADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
      wait for CLK_PERIOD;

      if rd_data(11 downto 0) /= v_color_expected then
        report "[FAIL] COLOR mismatch on vector " & integer'image(vec_index)
             & " expected=" & v_color_str
             & " got=" & integer'image(to_integer(unsigned(rd_data(11 downto 0))))
          severity error;
        vector_ok := false;
      end if;

      -- Clear IRQ
      axi4lite_write(REG_COMMAND_ADDR, CMD_CLEAR_KEEPIRQ, s_axi_wr_bus_in, s_axi_wr_bus_out);
      wait for 2 * CLK_PERIOD;

      axi4lite_read(REG_STATUS_ADDR, rd_data, s_axi_rd_bus_in, s_axi_rd_bus_out);
      wait for CLK_PERIOD;

      if rd_data(STATUS_BUSY_BIT) /= '0' then
        report "[FAIL] STATUS.busy should be 0 after clear_done on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      if rd_data(STATUS_DONE_BIT) /= '0' then
        report "[FAIL] STATUS.done should be 0 after clear_done on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      if rd_data(STATUS_IRQ_PENDING_BIT) /= '0' then
        report "[FAIL] STATUS.irq_pending should be 0 after clear_done on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      if rd_data(STATUS_IRQ_ENABLE_BIT) /= '1' then
        report "[FAIL] STATUS.irq_enable should stay 1 after clear_done on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      if irq /= '0' then
        report "[FAIL] IRQ should return low after clear_done on vector " & integer'image(vec_index)
          severity error;
        vector_ok := false;
      end if;

      if vector_ok then
        --report "[PASS] x=" & integer'image(v_x)
        --     & " y=" & integer'image(v_y)
        --     & " iter=" & integer'image(v_iter)
        --     & " => " & integer'image(v_res)
        --  severity note;
        pass_count := pass_count + 1;
      else
        fail_count := fail_count + 1;
      end if;

      wait for 2 * CLK_PERIOD;
    end loop;

    file_close(fd);

    report "=== FINISHED === PASS=" & integer'image(pass_count) & " FAIL=" & integer'image(fail_count)
      severity note;

    finish;
  end process;

end behavioral;
