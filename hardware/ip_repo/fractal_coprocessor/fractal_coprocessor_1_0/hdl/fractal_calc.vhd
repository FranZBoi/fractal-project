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
-- Last update: 2026-02-26
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity fractal_calc is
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
        result  : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end fractal_calc;

architecture Behavioral of fractal_calc is

    constant ROUND_C    : signed(EXTENDED_WIDTH-1 downto 0) := shift_left(to_signed(1, EXTENDED_WIDTH), Q_FRAC - 1); -- arrondi de 0.5 en Q2.29 
    constant ESCAPE_C   : signed(EXTENDED_WIDTH-1 downto 0) := shift_left(to_signed(4, EXTENDED_WIDTH), 2 * Q_FRAC); -- = 4 en 2 x Q2.29 (64 bits)
    constant LIMIT_C    : signed(EXTENDED_WIDTH-1 downto 0) := shift_left(to_signed(2, EXTENDED_WIDTH), Q_FRAC); -- = 2 en Q2.29 pour overflow

    type state_t is (IDLE, ITERATE, DONE);
    signal state : state_t := IDLE;

    signal cx, cy       : signed(DATA_WIDTH-1 downto 0) := (others => '0');
    signal zx, zy       : signed(DATA_WIDTH-1 downto 0) := (others => '0');
    signal iter_max     : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');
    signal iter_count   : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');

    signal result_reg   : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');
    signal done_reg     : std_logic := '0';

begin

done_o <= done_reg;
result <= std_logic_vector(result_reg);

process(clk_i)
    variable xx : signed(EXTENDED_WIDTH-1 downto 0); -- zx*zx                 (Q58, partie rÃ©elle au carrÃ©)
    variable yy : signed(EXTENDED_WIDTH-1 downto 0); -- zy*zy                 (Q58, partie imaginaire au carrÃ©)
    variable xy : signed(EXTENDED_WIDTH-1 downto 0); -- zx*zy                 (Q58, produit croisÃ©)
    variable nx : signed(EXTENDED_WIDTH-1 downto 0); -- zx*zx - zy*zy + cx    (prochain zx, avant resize en Q29)
    variable ny : signed(EXTENDED_WIDTH-1 downto 0); -- 2*zx*zy + cy          (prochain zy, avant resize en Q29)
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
                        cx <= signed(x_i);
                        cy <= signed(y_i);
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
                        xx := resize(zx * zx, EXTENDED_WIDTH);
                        yy := resize(zy * zy, EXTENDED_WIDTH);

                        if (xx + yy) > ESCAPE_C then
                            result_reg <= iter_count;
                            state <= DONE;
                        else
                            xy := resize(zx * zy, EXTENDED_WIDTH);

                            nx := shift_right(xx - yy + ROUND_C, Q_FRAC) + resize(cx, EXTENDED_WIDTH);
                            ny := shift_right(shift_left(xy, 1) + ROUND_C, Q_FRAC) + resize(cy, EXTENDED_WIDTH);

                            if (nx > LIMIT_C) or (nx < -LIMIT_C) or
                               (ny > LIMIT_C) or (ny < -LIMIT_C) then
                                result_reg <= iter_count + 1;
                                state <= DONE;
                            else
                                zx <= resize(nx, DATA_WIDTH);
                                zy <= resize(ny, DATA_WIDTH);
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
