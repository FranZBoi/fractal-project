--Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
--Copyright 2022-2024 Advanced Micro Devices, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2024.2 (win64) Build 5239630 Fri Nov 08 22:35:27 MST 2024
--Date        : Thu Mar  5 16:32:01 2026
--Host        : HEPIA-WS-1727 running 64-bit major release  (build 9200)
--Command     : generate_target mb_design_wrapper.bd
--Design      : mb_design_wrapper
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity mb_design_wrapper is
  port (
    H_sync_0 : out STD_LOGIC;
    V_sync_0 : out STD_LOGIC;
    clk_i : in STD_LOGIC;
    leds_o_tri_o : out STD_LOGIC_VECTOR ( 7 downto 0 );
    pixels_0 : out STD_LOGIC_VECTOR ( 11 downto 0 );
    reset_i : in STD_LOGIC
  );
end mb_design_wrapper;

architecture STRUCTURE of mb_design_wrapper is
  component mb_design is
  port (
    leds_o_tri_o : out STD_LOGIC_VECTOR ( 7 downto 0 );
    clk_i : in STD_LOGIC;
    reset_i : in STD_LOGIC;
    H_sync_0 : out STD_LOGIC;
    V_sync_0 : out STD_LOGIC;
    pixels_0 : out STD_LOGIC_VECTOR ( 11 downto 0 )
  );
  end component mb_design;
begin
mb_design_i: component mb_design
     port map (
      H_sync_0 => H_sync_0,
      V_sync_0 => V_sync_0,
      clk_i => clk_i,
      leds_o_tri_o(7 downto 0) => leds_o_tri_o(7 downto 0),
      pixels_0(11 downto 0) => pixels_0(11 downto 0),
      reset_i => reset_i
    );
end STRUCTURE;
