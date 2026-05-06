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
-- Module Name: vga_framebuffer - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: Frambuffer
--
-- Last update: 2026-03-05
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity vga_framebuffer is
    generic (
        WIDTH: integer := 640;
        HEIGHT: integer := 480;
		C_AXI_DATA_WIDTH: integer := 32;
		C_AXI_ADDR_WIDTH: integer := 4
    );
    port(
        clk_axi: in std_logic;
        clk_vga: in std_logic;
        wr_mem_addr: in std_logic_vector((C_AXI_ADDR_WIDTH - 1) downto 0);
        wr_mem_data: in std_logic_vector((C_AXI_DATA_WIDTH - 1) downto 0);
        wr_done: in std_logic;
        H_sync: out std_logic;
        V_sync: out std_logic;
        pixels: out std_logic_vector(11 downto 0)
    );
end vga_framebuffer;

architecture Behavioral of vga_framebuffer is
    component VGA_ctrl is
        generic(
            freq_clk: integer :=50000000;
            H_sync_polarity: std_logic := '1'; -- Sync polarity - 1 positive, 0 negative
            V_sync_polarity: std_logic := '1'; -- Sync polarity - 1 positive, 0 negative
            H_Visible: integer :=800; -- nombre de pixels visibles
            H_Front_porch: integer    :=56; -- nombre de cycles porch
            H_Sync_pulse: integer :=120; -- nombre de cycles H_sync
            H_Back_porch: integer :=64; -- nombre de cycles porch
            V_Visible: integer :=600; -- nombre de lignes visibles
            V_Front_porch: integer :=37; -- nombre de lignes porch
            V_Sync_pulse: integer :=6; -- nombre de lignes V_sync
            V_Back_porch: integer :=23 -- nombre de lignes porch
        );
        port( 
            clk: in std_logic; -- entry clk
            rst: in std_logic; -- reset
            Hcount: out std_logic_vector(12 downto 0); -- horizontal coords to show
            Vcount: out std_logic_vector(12 downto 0); -- vertical coords to show
            H_sync: out std_logic; -- horizontal sync signal
            V_sync: out std_logic; -- vertical sync signal
            blank: out std_logic; -- 0 if the pixel is shown, 1 if not (porch or sync)
            frame: out std_logic
        );
    end component;

    signal Hcount: std_logic_vector(12 downto 0);
    signal Vcount: std_logic_vector(12 downto 0);
    signal blank: std_logic;
    signal frame: std_logic;
    
    constant x_max: integer := WIDTH - 1;
    constant y_max: integer := HEIGHT - 1;
    
    type mem is array (0 to (WIDTH * HEIGHT) - 1) of std_logic_vector(11 downto 0);
    signal grid: mem := (others => "111100000000");
    signal mem_read_addr: integer;
    signal mem_write_addr: integer;
    signal mem_data_out: std_logic_vector(11 downto 0);
begin
    VGA_inst: VGA_ctrl
        -- generic map(10, '0', '0', WIDTH, 1, 1, 1, HEIGHT, 1, 1, 1) -- For debug and testbench faster
        generic map(31500000, '0', '0', WIDTH, 16, 64, 120, HEIGHT, 1, 3, 16)
        port map(clk_vga, '0', Hcount, Vcount, H_sync, V_sync, blank, frame);

    process(clk_vga)
    begin
        if rising_edge(clk_vga) then
            mem_data_out <= grid(mem_read_addr);
            -- If we are on the grid
            if blank = '0' and unsigned(Hcount) < WIDTH and unsigned(Vcount) < HEIGHT then
                pixels <= mem_data_out;
            else
                pixels <= (others => '0');
            end if;
        end if;
    end process;
    
    mem_read_addr <= to_integer(unsigned(Vcount)) * WIDTH + to_integer(unsigned(Hcount))
                 when (blank = '0' and unsigned(Hcount) < WIDTH and unsigned(Vcount) < HEIGHT)
                 else 0;
    mem_write_addr <= to_integer(unsigned(wr_mem_addr(C_AXI_ADDR_WIDTH-1 downto 2)));
    
    process(clk_axi)
    begin
        if rising_edge(clk_axi) then
            if wr_done = '1' then
                grid(mem_write_addr) <= wr_mem_data(11 downto 0);
            end if;
        end if;
    end process;

end Behavioral;
