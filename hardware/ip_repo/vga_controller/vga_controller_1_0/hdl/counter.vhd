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
-- Module Name: counter - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: counter
--
-- Last update: 2026-02-26
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.numeric_std.ALL;

entity counter is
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
end Counter;

architecture Behavioral of counter is
    signal reg_value: std_logic_vector(size-1 downto 0) := (others => '0');
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                reg_value <= (others => '0');
            elsif load = '1' then
                reg_value <= load_value;
            elsif enable = '1' then
                if increment = '1' then
                    if unsigned(reg_value) = unsigned(max_value) then
                        reg_value <= (others => '0');
                    else
                        reg_value <= std_logic_vector(unsigned(reg_value) + 1);
                    end if;
                else
                    if unsigned(reg_value) = 0 then
                        reg_value <= max_value;
                    else
                        reg_value <= std_logic_vector(unsigned(reg_value) - 1);
                    end if;
                end if;
            end if;
        end if;
    end process;
    counter_value <= reg_value;
end Behavioral;
