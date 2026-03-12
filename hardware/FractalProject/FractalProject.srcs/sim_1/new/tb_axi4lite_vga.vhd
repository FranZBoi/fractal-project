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
            vga_wr_x      : out std_logic_vector(8 downto 0);
            vga_wr_y      : out std_logic_vector(8 downto 0);
            vga_wr_data   : out std_logic_vector(11 downto 0);
            vga_wr_cmd    : out std_logic
        );
    end component axi4lite_vga;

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

    -- Adresses des registres VGA
    constant ADDR_X    : integer := 0;   -- 0x0
    constant ADDR_Y    : integer := 4;   -- 0x4
    constant ADDR_DATA : integer := 8;   -- 0x8
    constant ADDR_CMD  : integer := 12;  -- 0xC

    constant CMD_SEND : std_logic_vector(C_DATA_WIDTH-1 downto 0) := std_logic_vector(to_unsigned(1, C_DATA_WIDTH));

    -- Signaux de sortie VGA à observer
    signal vga_wr_x    : std_logic_vector(8 downto 0);
    signal vga_wr_y    : std_logic_vector(8 downto 0);
    signal vga_wr_data : std_logic_vector(11 downto 0);
    signal vga_wr_cmd  : std_logic;

    signal rd_data : std_logic_vector(31 downto 0) := (others => '0');

begin

    clk_proc: process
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

        -- Test 1 : écrire pixel rouge en (10, 20)
        axi4lite_write(ADDR_X,    x"0000000A", axi_write_in, axi_write_out); -- x=10
        wait for CLK_PERIOD;
        assert vga_wr_x = "000001010"
            report "wr_x should be 10"
            severity error;

        axi4lite_write(ADDR_Y,    x"00000014", axi_write_in, axi_write_out); -- y=20
        wait for CLK_PERIOD;
        assert vga_wr_y = "000010100"
            report "wr_y should be 20"
            severity error;

        axi4lite_write(ADDR_DATA, x"00000F00", axi_write_in, axi_write_out); -- rouge
        wait for CLK_PERIOD;
        assert vga_wr_data = x"F00"
            report "wr_data should be 0xF00 (red)"
            severity error;

        axi4lite_write(ADDR_CMD,  CMD_SEND,    axi_write_in, axi_write_out); -- send
        wait for CLK_PERIOD;
        assert vga_wr_cmd = '1'
            report "wr_cmd should pulse to 1 after SEND_CMD"
            severity error;

        wait for CLK_PERIOD;
        assert vga_wr_cmd = '0'
            report "wr_cmd should auto-clear after 1 cycle"
            severity error;

        -- Test 2 : lire back les registres X et Y
        axi4lite_read(ADDR_X, rd_data, axi_read_in, axi_read_out);
        wait for CLK_PERIOD;
        assert rd_data(8 downto 0) = "000001010"
            report "read back wr_x should be 10"
            severity error;

        axi4lite_read(ADDR_Y, rd_data, axi_read_in, axi_read_out);
        wait for CLK_PERIOD;
        assert rd_data(8 downto 0) = "000010100"
            report "read back wr_y should be 20"
            severity error;

        -- Test 3 : pixel vert en (0, 0)
        axi4lite_write(ADDR_X,    x"00000000", axi_write_in, axi_write_out);
        axi4lite_write(ADDR_Y,    x"00000000", axi_write_in, axi_write_out);
        axi4lite_write(ADDR_DATA, x"000000F0", axi_write_in, axi_write_out); -- vert
        axi4lite_write(ADDR_CMD,  CMD_SEND,    axi_write_in, axi_write_out);
        wait for CLK_PERIOD;
        assert vga_wr_cmd = '1'
            report "wr_cmd should pulse for green pixel"
            severity error;

        report "-- Simulation VGA completed successfully --" severity note;
        finish;
    end process;

    dut : axi4lite_vga
        generic map(
            C_AXI_DATA_WIDTH => C_AXI_DATA_WIDTH,
            C_AXI_ADDR_WIDTH => C_AXI_ADDR_WIDTH,
            C_DATA_WIDTH     => C_DATA_WIDTH,
            C_ADDR_WIDTH     => C_ADDR_WIDTH
        )
        port map(
            s_axi_aclk    => clk_i,
            s_axi_aresetn => resetn,

            s_axi_awaddr  => axi_write_out.awaddr,
            s_axi_awvalid => axi_write_out.awvalid,
            s_axi_awready => axi_write_in.awready,
            s_axi_wdata   => axi_write_out.wdata,
            s_axi_wstrb   => axi_write_out.wstrb,
            s_axi_wvalid  => axi_write_out.wvalid,
            s_axi_wready  => axi_write_in.wready,
            s_axi_bresp   => axi_write_in.bresp,
            s_axi_bvalid  => axi_write_in.bvalid,
            s_axi_bready  => axi_write_out.bready,

            s_axi_araddr  => axi_read_out.araddr,
            s_axi_arvalid => axi_read_out.arvalid,
            s_axi_arready => axi_read_in.arready,
            s_axi_rdata   => axi_read_in.rdata,
            s_axi_rresp   => axi_read_in.rresp,
            s_axi_rvalid  => axi_read_in.rvalid,
            s_axi_rready  => axi_read_out.rready,

            vga_wr_x      => vga_wr_x,
            vga_wr_y      => vga_wr_y,
            vga_wr_data   => vga_wr_data,
            vga_wr_cmd    => vga_wr_cmd
        );

end architecture;
