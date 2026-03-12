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
        C_ADDR_WIDTH : integer := 4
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
        
        wr_x: out std_logic_vector(8 downto 0);
        wr_y: out std_logic_vector(8 downto 0);
        wr_data: out std_logic_vector(11 downto 0);
        wr_cmd: out std_logic
    );
end vga_regs;

architecture Behavioral of vga_regs is

    constant REG_X_ADDR    : integer := 0;  -- 0x0
    constant REG_Y_ADDR    : integer := 4;  -- 0x4
    constant REG_DATA_ADDR : integer := 8;  -- 0x8
    constant REG_DONE_ADDR : integer := 12; -- 0xC
    
    constant SEND_CMD : integer := 1;

    signal reg_x : std_logic_vector(8 downto 0)  := (others => '0');
    signal reg_y : std_logic_vector(8 downto 0)  := (others => '0');
    signal reg_data : std_logic_vector(11 downto 0) := (others => '0');
    signal reg_send_cmd : std_logic := '0';
    
begin
    
    write_regs: process(resetn, clk_i)
    begin
        if resetn = '0' then
            reg_x <= (others => '0');
            reg_y <= (others => '0');
            reg_data <= (others => '0');
        elsif rising_edge(clk_i) then
            reg_send_cmd <= '0';
            if wr_valid_i = '1' then
                case to_integer(unsigned(wr_addr_i)) is
                    when REG_X_ADDR =>
                        reg_x <= wr_data_i(8 downto 0);
                    when REG_Y_ADDR =>
                        reg_y <= wr_data_i(8 downto 0);
                    when REG_DATA_ADDR =>
                        reg_data <= wr_data_i(11 downto 0);
                    when REG_DONE_ADDR =>
                        case to_integer(unsigned(wr_data_i)) is
                                when SEND_CMD =>
                                    reg_send_cmd <= '1';
                                when others =>
                                    null;
                            end case;
                    when others =>
                        null;
                end case;
            end if;
        end if;
    end process;
    
    read_regs: process(clk_i)
    begin
        if rising_edge(clk_i) then
            if rd_valid_i = '1' then
                case to_integer(unsigned(rd_addr_i)) is
                    when REG_X_ADDR =>
                        rd_data_o <= std_logic_vector(resize(unsigned(reg_x), C_DATA_WIDTH));
                    when REG_Y_ADDR =>
                        rd_data_o <= std_logic_vector(resize(unsigned(reg_y), C_DATA_WIDTH));
                    when REG_DATA_ADDR =>
                        rd_data_o <= std_logic_vector(resize(unsigned(reg_data), C_DATA_WIDTH));
                    when others =>
                        rd_data_o <= (others => '0');
                end case;
            end if;
        end if;
    end process;
    
    wr_x <= reg_x;
    wr_y <= reg_y;
    wr_data <= reg_data;
    wr_cmd <= reg_send_cmd;

end Behavioral;
