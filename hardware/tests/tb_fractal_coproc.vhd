library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.ALL;

use std.textio.all;
use ieee.std_logic_textio.all;
use std.env.finish;

entity tb_fractal_coproc is
end tb_fractal_coproc;

architecture tb of tb_fractal_coproc is

    --constant C_DATA_WIDTH  : integer := 32;
    --constant C_ADDR_WIDTH  : integer := 4;
    constant CLK_PERIOD    : time := 10 ns;
    
    signal clk_i    : std_logic := '0';
    signal resetn   : std_logic := '0';

    signal x_i      : std_logic_vector(31 downto 0); -- 32 bits ok ?
    signal y_i      : std_logic_vector(31 downto 0);
    signal iter_i   : std_logic_vector(15 downto 0); -- 16 bits ok ?
    signal result   : std_logic_vector(15 downto 0);
    
    signal start_i  : std_logic := '0';
    signal done_o   : std_logic;
    
    component fractal_coprocessor
        port (
            clk_i   : in  std_logic;
            resetn  : in  std_logic;
            x_i     : in  std_logic_vector(31 downto 0);
            y_i     : in  std_logic_vector(31 downto 0);
            iter_i  : in  std_logic_vector(15 downto 0);
            start_i : in  std_logic;
            done_o  : out std_logic;
            result  : out std_logic_vector(15 downto 0)
        );
    end component;
    
begin
    dut : fractal_coprocessor
        port map (
            clk_i   => clk_i,
            resetn  => resetn,
            x_i     => x_i,
            y_i     => y_i,
            iter_i  => iter_i,
            start_i => start_i,
            done_o  => done_o,
            result  => result
        );
        
    clk_i <= not clk_i after CLK_PERIOD/2;
    
    stim_proc : process
        file fd : text;
        variable ligne : line;
        constant file_name : string := "fractal_vectors.txt";
        
        variable v_x    : integer;
        variable v_y    : integer;
        variable v_iter : integer;
        variable v_res  : integer;
        variable v_char : character;
        variable pass   : integer := 0;
        variable fail   : integer := 0;

    begin
        resetn  <= '0';
        wait for 2 * CLK_PERIOD;
        resetn  <= '1';
        wait for CLK_PERIOD;

        file_open(fd, file_name, READ_MODE);

        while not endfile(fd) loop
            readline(fd, ligne);

            -- Ignorer commentaires et lignes vides
            next when ligne'length = 0;
            next when ligne(ligne'left) = '#';

            -- Parser les 4 champs séparés par des virgules
            read(ligne, v_x);    read(ligne, v_char);  -- consomme ','
            read(ligne, v_y);    read(ligne, v_char);
            read(ligne, v_iter); read(ligne, v_char);
            read(ligne, v_res);

            -- Appliquer les entrées au DUT
            x_i     <= std_logic_vector(to_signed(v_x,    32));
            y_i     <= std_logic_vector(to_signed(v_y,    32));
            iter_i  <= std_logic_vector(to_unsigned(v_iter, 16));
            start_i <= '1';
            wait for CLK_PERIOD;
            start_i <= '0';

            -- Attendre fin de calcul
            wait until rising_edge(clk_i) and done_o = '1';

            -- Comparer résultat
            if to_integer(unsigned(result)) = v_res then
                report "[PASS] x=" & integer'image(v_x)
                     & " y=" & integer'image(v_y)
                     & " iter=" & integer'image(v_iter)
                     & " => " & integer'image(to_integer(unsigned(result)))
                severity note;
                pass := pass + 1;
            else
                report "[FAIL] x=" & integer'image(v_x)
                     & " y=" & integer'image(v_y)
                     & " iter=" & integer'image(v_iter)
                     & " => attendu=" & integer'image(v_res)
                     & "  obtenu=" & integer'image(to_integer(unsigned(result)))
                severity error;
                fail := fail + 1;
            end if;

            wait for 2 * CLK_PERIOD;
        end loop;

        file_close(fd);

        report "=== FIN === PASS=" & integer'image(pass)
             & "  FAIL=" & integer'image(fail)
        severity note;

        finish;
    end process;

end tb;