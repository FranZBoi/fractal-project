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

entity fractal_regs is
  generic (
        C_DATA_WIDTH : integer := 32;
        C_ADDR_WIDTH : integer := 5;
        CALC_Q_FRAC: integer := 29;
        CALC_EXTENDED_WIDTH: integer := 64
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
        
        irq_o: out std_logic
    );
end fractal_regs;

architecture Behavioral of fractal_regs is

    component fractal_calc is
        generic (
            Q_FRAC: integer := 29; -- Q2.29
            DATA_WIDTH: integer := 32;
            EXTENDED_WIDTH: integer := 64
        );
        port (
            clk_i   : in  std_logic;
            resetn  : in  std_logic;
            x_i     : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            y_i     : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            iter_i  : in  std_logic_vector(DATA_WIDTH-1 downto 0);
            start_i : in  std_logic;
            done_o  : out std_logic;
            result  : out std_logic_vector(DATA_WIDTH-1 downto 0);
            color  : out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;

    constant REG_X_ADDR    : integer := 0;
    constant REG_Y_ADDR    : integer := 4;
    constant REG_ITER_ADDR : integer := 8;
    constant REG_RESULT_ADDR : integer := 12;
    constant REG_STATUS_ADDR : integer := 16;
    constant REG_COMMAND_ADDR : integer := 20;
    constant REG_COLOR_ADDR : integer := 24;
    
    constant CMD_START : integer := 1;
    constant CMD_IRQ_ENABLE : integer := 2;
    constant CMD_CLEAR_DONE : integer := 4;

    signal reg_x : std_logic_vector(C_DATA_WIDTH-1 downto 0)  := (others => '0');
    signal reg_y : std_logic_vector(C_DATA_WIDTH-1 downto 0)  := (others => '0');
    signal reg_iter : std_logic_vector(C_DATA_WIDTH-1 downto 0) := (others => '0');
    
    -- Status
    --  bit0 = busy
    --  bit1 = done
    --  bit2 = irq_pending
    --  bit3 = irq_enable
    signal reg_status : std_logic_vector(C_DATA_WIDTH-1 downto 0) := (others => '0');
    
    -- Command
    --  bit0 = start
    --  bit1 = irq_enable
    --  bit2 = clear_done
    signal reg_result : std_logic_vector(C_DATA_WIDTH-1 downto 0) := (others => '0');
    
    signal reg_color: std_logic_vector(C_DATA_WIDTH-1 downto 0) := (others => '0');
    
    signal reg_cmd_start: std_logic := '0';
    
    signal done: std_logic;
    signal result: std_logic_vector(C_DATA_WIDTH-1 downto 0);
    signal color: std_logic_vector(C_DATA_WIDTH-1 downto 0);
begin
    write_regs: process(resetn, clk_i)
    begin
        if resetn = '0' then
            reg_x <= (others => '0');
            reg_y <= (others => '0');
            reg_iter <= (others => '0');
            reg_status <= (others => '0');
            reg_result <= (others => '0');
            reg_color <= (others => '0');
            reg_cmd_start <= '0';
        elsif rising_edge(clk_i) then
            reg_cmd_start <= '0';
            if wr_valid_i = '1' then
                case to_integer(unsigned(wr_addr_i)) is
                    when REG_X_ADDR =>
                        reg_x <= wr_data_i;
                    when REG_Y_ADDR =>
                        reg_y <= wr_data_i;
                    when REG_ITER_ADDR =>
                        reg_iter <= wr_data_i;
                    when REG_COMMAND_ADDR =>
                        if wr_data_i(1) = '1' then -- IRQ Enable
                            reg_status(3) <= '1';
                        else
                            reg_status(3) <= '0';
                        end if;
                        
                        if wr_data_i(2) = '1' then -- Clear Done
                            reg_status(1) <= '0';
                            reg_status(2) <= '0';
                        end if;
                        
                        if (wr_data_i(0) = '1') and (reg_status(0) = '0') then -- Start
                            reg_cmd_start <= '1';
                            reg_status(0) <= '1'; -- busy
                            reg_status(1) <= '0'; -- done
                            reg_status(2) <= '0'; -- irq_pending
                        end if;
                    when others =>
                        null;
                end case;
            end if;
            
            if done = '1' then
                reg_status(0) <= '0'; -- busy
                reg_status(1) <= '1'; -- done
                reg_status(2) <= '1'; -- irq pending
                reg_result <= result;
                reg_color <= color;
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
                    when REG_ITER_ADDR =>
                        rd_data_o <= std_logic_vector(resize(unsigned(reg_iter), C_DATA_WIDTH));
                    when REG_RESULT_ADDR =>
                        rd_data_o <= std_logic_vector(resize(unsigned(reg_result), C_DATA_WIDTH));
                    when REG_STATUS_ADDR =>
                        rd_data_o <= std_logic_vector(resize(unsigned(reg_status), C_DATA_WIDTH));
                    when REG_COLOR_ADDR =>
                        rd_data_o <= std_logic_vector(resize(unsigned(reg_color), C_DATA_WIDTH));
                    when others =>
                        rd_data_o <= (others => '0');
                end case;
            end if;
        end if;
    end process;

    fractal_calc_i: fractal_calc
        generic map(
            Q_FRAC => CALC_Q_FRAC,
            DATA_WIDTH => C_DATA_WIDTH,
            EXTENDED_WIDTH => CALC_EXTENDED_WIDTH
        )
        port map(
            clk_i => clk_i,
            resetn => resetn,
            x_i => reg_x,
            y_i => reg_y,
            iter_i => reg_iter,
            start_i => reg_cmd_start,
            done_o => done,
            result => result,
            color => color
        );

    irq_o <= reg_status(2) and reg_status(3);

end Behavioral;
