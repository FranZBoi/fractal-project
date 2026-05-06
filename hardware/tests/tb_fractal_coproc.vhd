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
-- Authors: Francesco Corvaglia <francesc.corvagli@hes-so.ch>
--
-- Module Name: tb_fractal_coproc - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: testbench for the fractal calculator
--
-- Last update: 2026-05-03
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.ALL;

use std.textio.all;
use ieee.std_logic_textio.all;
use std.env.finish;

entity tb_fractal_coproc is
end tb_fractal_coproc;

architecture tb of tb_fractal_coproc is
    constant Q_FRAC: integer := 29;
    constant INTERNAL_Q_FRAC: integer := 40;
    constant DATA_WIDTH: integer := 32;

    constant CLK_PERIOD : time := 10 ns;
    
    signal clk_i : std_logic := '0';
    signal resetn : std_logic := '0';

    signal x_i : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal y_i : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal iter_i : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal result : std_logic_vector(DATA_WIDTH-1 downto 0);
    signal color : std_logic_vector(DATA_WIDTH-1 downto 0);
    
    signal start_i : std_logic := '0';
    signal done_o : std_logic;
    
    component fractal_calc
        generic (
            Q_FRAC: integer := 29;
            INTERNAL_Q_FRAC: integer := 40;
            DATA_WIDTH: integer := 32
        );
        port (
            clk_i : in std_logic;
            resetn : in std_logic;
            x_i : in std_logic_vector(DATA_WIDTH-1 downto 0);
            y_i : in std_logic_vector(DATA_WIDTH-1 downto 0);
            iter_i : in std_logic_vector(DATA_WIDTH-1 downto 0);
            start_i : in std_logic;
            done_o : out std_logic;
            result : out std_logic_vector(DATA_WIDTH-1 downto 0);
            color : out std_logic_vector(DATA_WIDTH-1 downto 0)
        );
    end component;
    
        function to_hex_string(slv : std_logic_vector(11 downto 0)) return string is
            variable s : string(1 to 3);
            variable nibble : std_logic_vector(3 downto 0);
            variable hex_char : character;
        begin
            for i in 0 to 2 loop
                nibble := slv(11 - (i*4) downto 8 - (i*4));
                case nibble is
                    when "0000" => hex_char := '0'; when "0001" => hex_char := '1';
                    when "0010" => hex_char := '2'; when "0011" => hex_char := '3';
                    when "0100" => hex_char := '4'; when "0101" => hex_char := '5';
                    when "0110" => hex_char := '6'; when "0111" => hex_char := '7';
                    when "1000" => hex_char := '8'; when "1001" => hex_char := '9';
                    when "1010" => hex_char := 'A'; when "1011" => hex_char := 'B';
                    when "1100" => hex_char := 'C'; when "1101" => hex_char := 'D';
                    when "1110" => hex_char := 'E'; when "1111" => hex_char := 'F';
                    when others => hex_char := 'X';
                end case;
                s(i+1) := hex_char;
            end loop;
            return s;
        end function;
    
begin
    dut : fractal_calc
        generic map (
            Q_FRAC => Q_FRAC,
            INTERNAL_Q_FRAC => INTERNAL_Q_FRAC,
            DATA_WIDTH => DATA_WIDTH
        )
        port map (
            clk_i => clk_i,
            resetn => resetn,
            x_i => x_i,
            y_i => y_i,
            iter_i => iter_i,
            start_i => start_i,
            done_o => done_o,
            result => result,
            color => color
        );
        
    clk_i <= not clk_i after CLK_PERIOD/2;
    
    stim_proc : process
        file fd : text;
        variable ligne : line;
        constant file_name : string := "fractal_vectors_colors.txt";
        
        variable v_x : integer;
        variable v_y : integer;
        variable v_iter : integer;
        variable v_res : integer;
        
        variable v_color_str : string(1 to 3); 
        variable v_color_expected : std_logic_vector(11 downto 0);
        
        variable v_char : character;
        variable pass : integer := 0;
        variable fail : integer := 0;

        function hex_char_to_slv(c : character) return std_logic_vector is
        begin
            case c is
                when '0' => return "0000"; when '1' => return "0001";
                when '2' => return "0010"; when '3' => return "0011";
                when '4' => return "0100"; when '5' => return "0101";
                when '6' => return "0110"; when '7' => return "0111";
                when '8' => return "1000"; when '9' => return "1001";
                when 'A'|'a' => return "1010"; when 'B'|'b' => return "1011";
                when 'C'|'c' => return "1100"; when 'D'|'d' => return "1101";
                when 'E'|'e' => return "1110"; when 'F'|'f' => return "1111";
                when others => return "0000";
            end case;
        end function;

    begin
        resetn <= '0';
        wait for 2 * CLK_PERIOD;
        resetn <= '1';
        wait for CLK_PERIOD;

        file_open(fd, file_name, READ_MODE);

        while not endfile(fd) loop
            readline(fd, ligne);

            -- Ignore empty lines and comments
            next when ligne'length = 0;
            next when ligne(ligne'left) = '#';

            -- Parse CSV: x, y, iter, result, color
            read(ligne, v_x);    read(ligne, v_char);
            read(ligne, v_y);    read(ligne, v_char);
            read(ligne, v_iter); read(ligne, v_char);
            read(ligne, v_res);  read(ligne, v_char);
            
            -- Get color
            read(ligne, v_char);
            read(ligne, v_color_str);
            v_color_expected := hex_char_to_slv(v_color_str(1)) &
                                hex_char_to_slv(v_color_str(2)) &
                                hex_char_to_slv(v_color_str(3));

            -- Write values to DUT
            x_i <= std_logic_vector(to_signed(v_x, DATA_WIDTH));
            y_i <= std_logic_vector(to_signed(v_y, DATA_WIDTH));
            iter_i <= std_logic_vector(to_unsigned(v_iter, DATA_WIDTH));
            start_i <= '1';
            wait for CLK_PERIOD;
            start_i <= '0';

            -- Wait done
            wait until rising_edge(clk_i) and done_o = '1';

            -- Check result and color
            if (to_integer(unsigned(result)) = v_res) and (color(11 downto 0) = v_color_expected) then
                pass := pass + 1;
            else
                report "[FAIL] x=" & integer'image(v_x)
                     & " y=" & integer'image(v_y)
                     & " iter=" & integer'image(v_iter)
                     & " => iter_attendu=" & integer'image(v_res)
                     & " iter_obtenu=" & integer'image(to_integer(unsigned(result)))
                     & " | color_attendu=" & v_color_str
                     & " color_obtenu=" & to_hex_string(color(11 downto 0))
                severity error;
                fail := fail + 1;
            end if;

            wait for 2 * CLK_PERIOD;
        end loop;

        file_close(fd);

        report "=== FINISHED === PASS=" & integer'image(pass) & "  FAIL=" & integer'image(fail)
        severity note;

        finish;
    end process;

end tb;