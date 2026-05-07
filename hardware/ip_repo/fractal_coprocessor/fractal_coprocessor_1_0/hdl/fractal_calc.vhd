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
-- Module Name: fractal_calc - arch
-- Target Device: digilentinc.com:nexys_video:part0:1.2 xc7a200tsbg484-1
-- Tool version: 2024.2
-- Description: Calculation of the mandelbrot fractal
--
-- Last update: 2026-05-03
--
---------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity fractal_calc is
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
end fractal_calc;

architecture Behavioral of fractal_calc is

    component palette_rom is
        port (
            clka : in std_logic;
            wea : in std_logic_vector(0 downto 0);
            addra : in std_logic_vector(13 downto 0);
            dina : in std_logic_vector(11 downto 0);
            douta : out std_logic_vector(11 downto 0)
        );
    end component;

    constant PRECISION_DIFF : integer := INTERNAL_Q_FRAC - Q_FRAC;
    constant INTERNAL_WIDTH : integer := 48;
    constant INTERNAL_EXT_WIDTH : integer := INTERNAL_WIDTH * 2;

    constant ROUND_C : signed(INTERNAL_EXT_WIDTH-1 downto 0) := shift_left(to_signed(1, INTERNAL_EXT_WIDTH), INTERNAL_Q_FRAC - 1);
    constant ESCAPE_C : signed(INTERNAL_EXT_WIDTH-1 downto 0) := shift_left(to_signed(4, INTERNAL_EXT_WIDTH), 2 * INTERNAL_Q_FRAC);
    constant LIMIT_C : signed(INTERNAL_EXT_WIDTH-1 downto 0) := shift_left(to_signed(2, INTERNAL_EXT_WIDTH), INTERNAL_Q_FRAC);

    type state_t is (IDLE, ITER_MUL_XX, ITER_MUL_YY, ITER_MUL_XY, ITER_ESCAPE, ITER_NEXT, ITER_LIMIT, WAIT_ROM_1, WAIT_ROM_2, WAIT_ROM_3, DONE);
    signal state : state_t := IDLE;

    signal cx, cy : signed(INTERNAL_WIDTH-1 downto 0) := (others => '0');
    signal zx, zy : signed(INTERNAL_WIDTH-1 downto 0) := (others => '0');

    signal xx_reg : signed(INTERNAL_EXT_WIDTH-1 downto 0) := (others => '0');
    signal yy_reg : signed(INTERNAL_EXT_WIDTH-1 downto 0) := (others => '0');
    signal xy_reg : signed(INTERNAL_EXT_WIDTH-1 downto 0) := (others => '0');
    signal nx_reg : signed(INTERNAL_EXT_WIDTH-1 downto 0) := (others => '0');
    signal ny_reg : signed(INTERNAL_EXT_WIDTH-1 downto 0) := (others => '0');

    signal iter_max : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');
    signal iter_count : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');

    signal result_reg : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');
    signal color_reg : unsigned(DATA_WIDTH-1 downto 0) := (others => '0');
    signal done_reg : std_logic := '0';

    signal rom_addr : std_logic_vector(13 downto 0);
    signal rom_dout : std_logic_vector(11 downto 0);

begin

    done_o <= done_reg;
    result <= std_logic_vector(result_reg);
    color  <= std_logic_vector(color_reg);

    rom_addr <= std_logic_vector(result_reg(13 downto 0));

    color_palette_inst : palette_rom
        port map (
            clka => clk_i,
            wea => "0",
            addra => rom_addr,
            dina => (others => '0'),
            douta => rom_dout
        );

    process(clk_i)
    begin
        if rising_edge(clk_i) then
            if resetn = '0' then
                state <= IDLE;
                cx <= (others => '0');
                cy <= (others => '0');
                zx <= (others => '0');
                zy <= (others => '0');
                xx_reg <= (others => '0');
                yy_reg <= (others => '0');
                xy_reg <= (others => '0');
                nx_reg <= (others => '0');
                ny_reg <= (others => '0');
                iter_max <= (others => '0');
                iter_count <= (others => '0');
                result_reg <= (others => '0');
                color_reg <= (others => '0');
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
                            xx_reg <= (others => '0');
                            yy_reg <= (others => '0');
                            xy_reg <= (others => '0');
                            nx_reg <= (others => '0');
                            ny_reg <= (others => '0');
                            iter_count <= (others => '0');
                            result_reg <= (others => '0');
                            color_reg <= (others => '0');
                            state <= ITER_MUL_XX;
                        end if;

                    when ITER_MUL_XX =>
                        if iter_count >= iter_max then
                            result_reg <= iter_max;
                            state <= WAIT_ROM_1;
                        else
                            xx_reg <= resize(zx * zx, INTERNAL_EXT_WIDTH);
                            state <= ITER_MUL_YY;
                        end if;

                    when ITER_MUL_YY =>
                        yy_reg <= resize(zy * zy, INTERNAL_EXT_WIDTH);
                        state <= ITER_MUL_XY;

                    when ITER_MUL_XY =>
                        xy_reg <= resize(zx * zy, INTERNAL_EXT_WIDTH);
                        state <= ITER_ESCAPE;

                    when ITER_ESCAPE =>
                        if (xx_reg + yy_reg) > ESCAPE_C then
                            result_reg <= iter_count;
                            state <= WAIT_ROM_1;
                        else
                            state <= ITER_NEXT;
                        end if;

                    when ITER_NEXT =>
                        nx_reg <= shift_right(xx_reg - yy_reg + ROUND_C, INTERNAL_Q_FRAC) + resize(cx, INTERNAL_EXT_WIDTH);
                        ny_reg <= shift_right(shift_left(xy_reg, 1) + ROUND_C, INTERNAL_Q_FRAC) + resize(cy, INTERNAL_EXT_WIDTH);
                        state <= ITER_LIMIT;

                    when ITER_LIMIT =>
                        if (nx_reg > LIMIT_C) or (nx_reg < -LIMIT_C) or
                           (ny_reg > LIMIT_C) or (ny_reg < -LIMIT_C) then
                            result_reg <= iter_count + 1;
                            state <= WAIT_ROM_1;
                        else
                            zx <= resize(nx_reg, INTERNAL_WIDTH);
                            zy <= resize(ny_reg, INTERNAL_WIDTH);
                            iter_count <= iter_count + 1;
                            state <= ITER_MUL_XX;
                        end if;

                    when WAIT_ROM_1 =>
                        state <= WAIT_ROM_2;

                    when WAIT_ROM_2 =>
                        state <= WAIT_ROM_3;

                    when WAIT_ROM_3 =>
                        color_reg <= resize(unsigned(rom_dout), DATA_WIDTH);
                        state <= DONE;

                    when DONE =>
                        done_reg <= '1';
                        state <= IDLE;
                end case;
            end if;
        end if;
    end process;

end Behavioral;
