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
-- Module Name: vga_regs - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: vga_regs
--
-- Last update: 2026-02-26
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity vga_regs is
  generic (
        C_DATA_WIDTH : integer := 32;
        C_ADDR_WIDTH : integer := 10
    );
    port (
        clk_i: in std_logic;
        resetn: in std_logic;
        
        wr_valid_i: in std_logic;
        wr_addr_i: in std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
        wr_data_i: in std_logic_vector((C_DATA_WIDTH - 1) downto 0);
        
        rd_valid_i: in std_logic;
        rd_addr_i: in std_logic_vector((C_ADDR_WIDTH - 1) downto 0);
        rd_data_o: out std_logic_vector((C_DATA_WIDTH - 1) downto 0);
        
        tx_valid_o: out std_logic;
        tx_data_o: out std_logic_vector(7 downto 0);
        tx_busy_i: in std_logic;
        
        rx_valid_i: in std_logic;
        rx_data_i: in std_logic_vector(7 downto 0)
    );
end vga_regs;

architecture Behavioral of vga_regs is

    constant command_reg_const: integer := 0;
    
    constant command_send_data_const: integer := 1;
    
    -- 8 bits data to UART
    constant data_tx_reg_const: integer := 4;
    
    -- 8 bits data from UART
    constant data_rx_reg_const: integer := 8;
    
    -- bit 0: tx busy
    -- bit 1: new data in data_rx
    constant status_reg_const: integer := 12;

    signal data_tx_reg_value: std_logic_vector((C_DATA_WIDTH - 1) downto 0);
    signal data_rx_reg_value: std_logic_vector((C_DATA_WIDTH - 1) downto 0);
    signal status_reg_value: std_logic_vector((C_DATA_WIDTH - 1) downto 0);
    
    signal tx_valid: std_logic;
    signal rd_data: std_logic_vector((C_DATA_WIDTH - 1) downto 0);
begin
    
    data_tx_reg: process(resetn, clk_i)
    begin
        if resetn = '0' then
            data_tx_reg_value <= (others => '0');
        elsif rising_edge(clk_i) then
            if wr_valid_i = '1' and to_integer(unsigned(wr_addr_i)) = data_tx_reg_const then
                data_tx_reg_value <= wr_data_i;
            end if;
        end if;
    end process;
    
    data_rx_reg: process(resetn, clk_i)
    begin
        if resetn = '0' then
            data_rx_reg_value <= (others => '0');
        elsif rising_edge(clk_i) then
            if rx_valid_i = '1' then
                data_rx_reg_value(7 downto 0) <= rx_data_i;
            end if;
        end if;
    end process;
    
    status_reg: process(resetn, clk_i)
    begin
        if resetn = '0' then
            status_reg_value <= (others => '0');
        elsif rising_edge(clk_i) then
            if rx_valid_i = '1' then
                status_reg_value(1) <= '1';
            elsif rd_valid_i = '1' and to_integer(unsigned(rd_addr_i)) = data_rx_reg_const then
                status_reg_value(1) <= '0';
            end if;
            status_reg_value(0) <= tx_busy_i;
        end if;
    end process;
    
    command_reg: process(clk_i)
    begin
        if rising_edge(clk_i) then
            
            tx_valid <= '0';
            
            if to_integer(unsigned(wr_addr_i)) = command_reg_const and wr_valid_i = '1' then
            
                case to_integer(unsigned(wr_data_i)) is
                    when command_send_data_const =>
                        tx_valid <= '1';
                    when others =>
                        null;
                end case;
            end if;
        end if;
    end process;
    
    read_data: process(clk_i)
    begin
        if resetn = '0' then
            rd_data <= (others => '0');
        elsif rising_edge(clk_i) then
            
            if rd_valid_i = '1' then
                case to_integer(unsigned(rd_addr_i)) is
                    when data_rx_reg_const =>
                        rd_data <= data_rx_reg_value;
                    when status_reg_const =>
                        rd_data <= status_reg_value;
                    when others =>
                        rd_data <= (others => '0');
                end case;
            end if;
        end if;
    end process;
    
    tx_valid_o <= tx_valid;
    rd_data_o <= rd_data;
    tx_data_o <= data_tx_reg_value(7 downto 0);

end Behavioral;
