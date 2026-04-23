--Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
--Copyright 2022-2024 Advanced Micro Devices, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2024.2 (win64) Build 5239630 Fri Nov 08 22:35:27 MST 2024
--Date        : Thu Apr  2 15:06:22 2026
--Host        : HEPIA-WS-1643 running 64-bit major release  (build 9200)
--Command     : generate_target microblaze_design_wrapper.bd
--Design      : microblaze_design_wrapper
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity microblaze_design_wrapper is
  port (
    H_sync_0 : out STD_LOGIC;
    V_sync_0 : out STD_LOGIC;
    pixels_0 : out STD_LOGIC_VECTOR ( 11 downto 0 );
    reset : in STD_LOGIC;
    sys_clock : in STD_LOGIC;
    usb_uart_rxd : in STD_LOGIC;
    usb_uart_txd : out STD_LOGIC
  );
end microblaze_design_wrapper;

architecture STRUCTURE of microblaze_design_wrapper is
  component microblaze_design is
  port (
    usb_uart_rxd : in STD_LOGIC;
    usb_uart_txd : out STD_LOGIC;
    V_sync_0 : out STD_LOGIC;
    H_sync_0 : out STD_LOGIC;
    pixels_0 : out STD_LOGIC_VECTOR ( 11 downto 0 );
    sys_clock : in STD_LOGIC;
    reset : in STD_LOGIC
  );
  end component microblaze_design;
begin
microblaze_design_i: component microblaze_design
     port map (
      H_sync_0 => H_sync_0,
      V_sync_0 => V_sync_0,
      pixels_0(11 downto 0) => pixels_0(11 downto 0),
      reset => reset,
      sys_clock => sys_clock,
      usb_uart_rxd => usb_uart_rxd,
      usb_uart_txd => usb_uart_txd
    );
end STRUCTURE;
