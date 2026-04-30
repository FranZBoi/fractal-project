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
-- Author: Francesco Corvaglia <francesc.corvagli@hes-so.ch>
--
-- Module Name: fractal_coprocessor - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: fractal coprocessor
--
-- Last update: 2026-03-26
--
---------------------------------------------------------------------------------

# Coordonnées haut gauche
x_min = -0.734497597  # Re (gauche)
y_max = 0.242721075   # Im (haut)

# Coordonnées bas droite
x_max = -0.731041987  # Re (droite)
y_min = 0.239506045   # Im (bas)

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity fractal_calc is
    generic (
        Q_FRAC: integer := 29; -- Q2.29
        INTERNAL_Q_FRAC: integer := 40;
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
        result  : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end fractal_calc;

architecture Behavioral of fractal_calc is

    -- Calcul de la différence de précision pour aligner les signaux 32 bits
    constant PRECISION_DIFF : integer := INTERNAL_Q_FRAC - Q_FRAC;
    
    -- Largeurs de bus internes pour supporter INTERNAL_Q_FRAC=40
    constant INTERNAL_WIDTH : integer := 48; -- 8 bits entiers + 40 bits fractionnaires
    constant INTERNAL_EXT_WIDTH : integer := INTERNAL_WIDTH * 2; -- 96 bits pour éviter l'overflow des carrés
    
    constant ROUND_C    : signed(INTERNAL_EXT_WIDTH-1 downto 0) := shift_left(to_signed(1, INTERNAL_EXT_WIDTH), INTERNAL_Q_FRAC - 1); 
    constant ESCAPE_C   : signed(INTERNAL_EXT_WIDTH-1 downto 0) := shift_left(to_signed(4, INTERNAL_EXT_WIDTH), 2 * INTERNAL_Q_FRAC); 
    constant LIMIT_C    : signed(INTERNAL_EXT_WIDTH-1 downto 0) := shift_left(to_signed(2, INTERNAL_EXT_WIDTH), INTERNAL_Q_FRAC); 

    type state_t is (IDLE, ITERATE, DONE);
    signal state : state_t := IDLE;

    -- on passe les signaux de calcul en INTERNAL_WIDTH (48 bits)
    signal cx, cy       : signed(INTERNAL_WIDTH-1 downto 0) := (others => '0');
    signal zx, zy       : signed(INTERNAL_WIDTH-1 downto 0) := (others => '0');
    
    signal iter_max     : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');
    signal iter_count   : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');

    signal result_reg   : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');
    signal done_reg     : std_logic := '0';

begin

done_o <= done_reg;
result <= std_logic_vector(result_reg);

process(clk_i)
    -- passent en 96 bits
    variable xx : signed(INTERNAL_EXT_WIDTH-1 downto 0); 
    variable yy : signed(INTERNAL_EXT_WIDTH-1 downto 0); 
    variable xy : signed(INTERNAL_EXT_WIDTH-1 downto 0); 
    variable nx : signed(INTERNAL_EXT_WIDTH-1 downto 0); 
    variable ny : signed(INTERNAL_EXT_WIDTH-1 downto 0); 
begin
    if rising_edge(clk_i) then
        if resetn = '0' then
            state <= IDLE;
            cx <= (others => '0');
            cy <= (others => '0');
            zx <= (others => '0');
            zy <= (others => '0');
            iter_max <= (others => '0');
            iter_count <= (others => '0');
            result_reg <= (others => '0');
            done_reg <= '0';

        else
            case state is

                when IDLE =>
                    done_reg <= '0';

                    if start_i = '1' then
                        cx <= shift_left(resize(signed(x_i), INTERNAL_WIDTH), PRECISION_DIFF);
                        cy <= shift_left(resize(signed(y_i), INTERNAL_WIDTH), PRECISION_DIFF);
                        iter_max <= unsigned(iter_i);

                        zx <= (others => '0');
                        zy <= (others => '0');
                        iter_count <= (others => '0');
                        result_reg <= (others => '0');

                        state <= ITERATE;
                    end if;

                when ITERATE =>
                    if iter_count >= iter_max then
                        result_reg <= iter_max;
                        state <= DONE;
                    else
                        xx := resize(zx * zx, INTERNAL_EXT_WIDTH);
                        yy := resize(zy * zy, INTERNAL_EXT_WIDTH);

                        if (xx + yy) > ESCAPE_C then
                            result_reg <= iter_count;
                            state <= DONE;
                        else
                            xy := resize(zx * zy, INTERNAL_EXT_WIDTH);

                            -- On utilise INTERNAL_Q_FRAC et INTERNAL_EXT_WIDTH pour les shifts et resizes
                            nx := shift_right(xx - yy + ROUND_C, INTERNAL_Q_FRAC) + resize(cx, INTERNAL_EXT_WIDTH);
                            ny := shift_right(shift_left(xy, 1) + ROUND_C, INTERNAL_Q_FRAC) + resize(cy, INTERNAL_EXT_WIDTH);

                            if (nx > LIMIT_C) or (nx < -LIMIT_C) or
                               (ny > LIMIT_C) or (ny < -LIMIT_C) then
                                result_reg <= iter_count + 1;
                                state <= DONE;
                            else
                                -- Remise au format registre (48 bits)
                                zx <= resize(nx, INTERNAL_WIDTH);
                                zy <= resize(ny, INTERNAL_WIDTH);
                                iter_count <= iter_count + 1;
                            end if;
                        end if;
                    end if;

                when DONE =>
                    done_reg <= '1';
                    state <= IDLE;

            end case;
        end if;
    end if;
end process;

end Behavioral;
