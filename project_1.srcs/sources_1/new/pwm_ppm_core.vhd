
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity pwm_ppm_core is
    Port (
        clk        : in  STD_LOGIC;
        rst        : in  STD_LOGIC;
        sample_in  : in  STD_LOGIC_VECTOR(11 downto 0);
        pwm_out    : out STD_LOGIC;
        ppm_out    : out STD_LOGIC;
        frame_sync : out STD_LOGIC
    );
end pwm_ppm_core;

architecture Behavioral of pwm_ppm_core is

    constant FRAME_TICKS : integer := 4096;
    constant PPM_WIDTH   : integer := 256;
    constant SYNC_WIDTH  : integer := 64;

    signal counter : integer range 0 to 4095 := 0;

    signal pwm_width : integer range 0 to 4095 := 0;

    signal ppm_position : integer range 128 to 3711 := 128;

begin

    process(clk)

        variable s : integer range 0 to 4095;
        variable w : integer range 0 to 4095;
        variable p : integer range 128 to 3711;

    begin

        if rising_edge(clk) then

            if rst = '1' then

                counter      <= 0;
                pwm_width    <= 0;
                ppm_position <= 128;

                pwm_out    <= '0';
                ppm_out    <= '0';
                frame_sync <= '0';

            else

                w := pwm_width;
                p := ppm_position;

                -- Lay mau tin hieu dau vao
                if counter = 0 then

                    s := to_integer(unsigned(sample_in));

                    w := s;
                    p := 128 + (s * 7) / 8;

                    pwm_width    <= w;
                    ppm_position <= p;

                end if;

                -- Dieu che PWM
                if counter < w then
                    pwm_out <= '1';
                else
                    pwm_out <= '0';
                end if;

                -- Dieu che PPM
                if counter >= p and
                   counter < p + PPM_WIDTH then

                    ppm_out <= '1';

                else

                    ppm_out <= '0';

                end if;

                -- Tao xung dong bo
                if counter < SYNC_WIDTH then
                    frame_sync <= '1';
                else
                    frame_sync <= '0';
                end if;

                -- Bo dem chu ky
                if counter = FRAME_TICKS - 1 then
                    counter <= 0;
                else
                    counter <= counter + 1;
                end if;

            end if;

        end if;

    end process;

end Behavioral;
