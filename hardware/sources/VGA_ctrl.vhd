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
-- Module Name: VGA_ctrl - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: VGA_ctrl
--
-- Last update: 2026-02-26
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity VGA_ctrl is
    generic(
        freq_clk: integer := 50000000; -- Target VGA frequency
        H_sync_polarity: std_logic := '1'; -- Sync polarity - 1 positive, 0 negative
        V_sync_polarity: std_logic := '1'; -- Sync polarity - 1 positive, 0 negative
        H_Visible: integer := 800; -- number of visible pixels
        H_Front_porch: integer	:= 56; -- number of porch cycle
        H_Sync_pulse: integer := 120; -- number of H_sync cycle
        H_Back_porch: integer := 64; -- number of porch cycle
        V_Visible: integer := 600; -- number of visible lines
        V_Front_porch: integer := 37; -- number of lines in porch
        V_Sync_pulse: integer := 6; -- number of lines in V_sync
        V_Back_porch: integer := 23 -- number of lines in porch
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
end VGA_ctrl;

architecture Behavioral of VGA_ctrl is
    component counter is
	  generic(size: integer := 8);
	  port(
        clk: in std_logic;
        rst: in std_logic;
        load: in std_logic;
        enable: in std_logic;
        increment: in std_logic;
        load_value: in std_logic_vector(size-1 downto 0);
        max_value: in std_logic_vector(size-1 downto 0);
        counter_value: out std_logic_vector(size-1 downto 0)
	  );
	end component;

    constant h_max: integer := H_Sync_pulse + H_Back_porch + H_Visible + H_Front_porch;
    constant h_max_vect: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(h_max - 1, 13));

    constant v_max: integer := V_Sync_pulse + V_Back_porch + V_Visible + V_Front_porch;
    constant v_max_vect: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(v_max - 1, 13));

    
    constant h_sync_pulse_min: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(0, 13));
    constant h_sync_pulse_max: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(H_Sync_pulse, 13));
    
    constant v_sync_pulse_min: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(0, 13));
    constant v_sync_pulse_max: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(V_Sync_pulse, 13));

    
    constant h_blank_min: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(H_Sync_pulse + H_Back_porch, 13));
    constant h_blank_max: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(H_Sync_pulse + H_Back_porch + H_Visible, 13));
    
    constant v_blank_min: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(V_Sync_pulse + V_Back_porch, 13));
    constant v_blank_max: std_logic_vector(12 downto 0) := std_logic_vector(to_unsigned(V_Sync_pulse + V_Back_porch + V_Visible, 13));

    signal v_enable: std_logic;

    signal load_value: std_logic_vector(12 downto 0);

    signal h_value: std_logic_vector(12 downto 0);
    signal v_value: std_logic_vector(12 downto 0);

    signal h_sync_pulse_value: std_logic;
    signal v_sync_pulse_value: std_logic;

    signal blank_value: std_logic;
    signal frame_value: std_logic;
begin
    load_value <= (others => '0');

    h_counter: counter
        generic map(size => 13)
        port map(
            clk => clk,
            rst => rst,
            load => '0',
            enable => '1',
            increment => '1',
            load_value => load_value,
            max_value => h_max_vect,
            counter_value => h_value
        );

    v_enable <= '1' when h_value = h_max_vect else '0';

    v_counter: counter
        generic map(size => 13)
        port map(
            clk => clk,
            rst => rst,
            load => '0',
            enable => v_enable,
            increment => '1',
            load_value => load_value,
            max_value => v_max_vect,
            counter_value => v_value
        );

    h_sync_pulse_value <= H_sync_polarity when h_value >= h_sync_pulse_min and h_value < h_sync_pulse_max else not H_sync_polarity;
    v_sync_pulse_value <= V_sync_polarity when v_value >= v_sync_pulse_min and v_value < v_sync_pulse_max else not V_sync_polarity;

    blank_value <= '0' when h_value >= h_blank_min and h_value < h_blank_max and v_value >= v_blank_min and v_value < v_blank_max else '1';

    frame_value <= '1' when v_value = v_max_vect else '0';

    Sync: process(clk)
    begin
        if rising_edge(clk) then
            Hcount <= std_logic_vector(unsigned(h_value) - unsigned(h_blank_min));
            Vcount <= std_logic_vector(unsigned(v_value) - unsigned(v_blank_min));
            H_sync <= h_sync_pulse_value;
            V_sync <= v_sync_pulse_value;
            blank <= blank_value;
            frame <= frame_value;
        end if;
    end process Sync;

end Behavioral;
