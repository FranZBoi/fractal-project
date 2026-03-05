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
-- Module Name: vga_controller - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: vga_controller
--
-- Last update: 2026-02-26
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity vga_controller is
    port(
        clk_axi: in std_logic;
        clk_vga: in std_logic;
        rst: in std_logic;
        wr_x: in std_logic_vector(8 downto 0);
        wr_y: in std_logic_vector(8 downto 0);
        wr_data: in std_logic_vector(11 downto 0); -- couleur
        wr_done: in std_logic; -- une fois les 3 remplis
        H_sync: out std_logic;
        V_sync: out std_logic;
        pixels: out std_logic_vector(11 downto 0)
    );
end vga_controller;

architecture Behavioral of vga_controller is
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
            clk_axi: in std_logic; -- clk d'entree AXI
            clk_vga: in std_logic; -- clk de sortie VGA
            rst: in std_logic; -- reset
            Hcount: out std_logic_vector(12 downto 0); -- Cordonnee du pixel horizontale Ã  afficher
            Vcount: out std_logic_vector(12 downto 0); -- Cordonnee du pixel horizontale Ã  afficher
            H_sync: out std_logic; -- Signal de synchronization
            V_sync: out std_logic; -- Signal de synchronization
            blank: out std_logic; -- 0 si pixel visible, 1 si non visible (porch ou sync)
            frame: out std_logic
        );
    end component;

    signal Hcount: std_logic_vector(12 downto 0);
    signal Vcount: std_logic_vector(12 downto 0);
    signal blank: std_logic;
    signal frame: std_logic;
    
    constant x_size: integer := 480;
    constant y_size: integer := 480;
    constant x_max: integer := x_size - 1;
    constant y_max: integer := y_size - 1;
    
    type mem is array (0 to (x_size * y_size) - 1) of std_logic_vector(11 downto 0);
    signal grid: mem := (others => (others => '0'));
    signal mem_read_addr: integer;
    signal mem_write_addr: integer;
    signal mem_data_out: std_logic_vector(11 downto 0);
    
    signal read_addr_vec  : std_logic_vector(17 downto 0);
    signal write_addr_vec : std_logic_vector(17 downto 0);

begin
    VGA_inst: VGA_ctrl
        -- generic map(10, '0', '0', 10, 1, 1, 1, 10, 1, 1, 1)
        generic map(31500000, '0', '0', 640, 16, 64, 120, 480, 1, 3, 16)
        port map(clk_axi, clk_vga, rst, Hcount, Vcount, H_sync, V_sync, blank, frame);

    process(clk_vga)
    begin
        if rising_edge(clk_vga) then
            mem_data_out <= grid(mem_read_addr);
            -- Si on est sur la grille
            if blank = '0' and unsigned(Hcount) < 480 and unsigned(Vcount) < 480 then
                -- Afficher la mémoire
                pixels <= mem_data_out;
            else
                pixels <= (others => '0');
            end if;
        end if;
    end process;
    
--    mem_read_addr <= to_integer(unsigned(Vcount(8 downto 0)) & unsigned(Hcount(8 downto 0)));
--    mem_write_addr <= to_integer(unsigned(wr_y) & unsigned(wr_x));
    read_addr_vec  <= Vcount(8 downto 0) & Hcount(8 downto 0);
    write_addr_vec <= wr_y & wr_x;
    mem_read_addr  <= to_integer(unsigned(read_addr_vec));
    mem_write_addr <= to_integer(unsigned(write_addr_vec));
    
    process(clk_axi, wr_done)
    begin
        if rising_edge(clk_axi) then
            if wr_done = '1' then
                grid(mem_write_addr) <= wr_data;
            end if;
        end if;
    end process;

end Behavioral;
