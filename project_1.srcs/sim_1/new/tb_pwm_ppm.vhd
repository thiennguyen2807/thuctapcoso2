
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_pwm_ppm is
end tb_pwm_ppm;

architecture Behavioral of tb_pwm_ppm is

    constant CLK_PERIOD : time := 10 ns;

    signal clk : STD_LOGIC := '0';
    signal rst : STD_LOGIC := '1';

    signal sample_in : STD_LOGIC_VECTOR(11 downto 0)
                       := (others => '0');

    signal pwm_out    : STD_LOGIC;
    signal ppm_out    : STD_LOGIC;
    signal frame_sync : STD_LOGIC;

    signal finished : boolean := false;

    type sample_array is array (natural range <>) of integer;

    constant sine_samples : sample_array := (
        2048, 2831, 3495, 3939,
        4095, 3939, 3495, 2831,
        2048, 1264, 600, 156,
        0, 156, 600, 1264
    );

begin

    -- Tao clock 100 MHz
    clk <= not clk after CLK_PERIOD / 2
           when not finished else '0';

    -- Ket noi khoi dieu che
    DUT : entity work.pwm_ppm_core

        port map (
            clk        => clk,
            rst        => rst,
            sample_in  => sample_in,
            pwm_out    => pwm_out,
            ppm_out    => ppm_out,
            frame_sync => frame_sync
        );

    stimulus : process

        procedure check_frame(level : integer) is

            constant position : integer :=
                128 + (level * 7) / 8;

        begin

            sample_in <=
                std_logic_vector(to_unsigned(level, 12));

            for i in 0 to 4095 loop

                wait until rising_edge(clk);
                wait for 1 ns;

                -- Kiem tra PWM
                assert (pwm_out = '1') = (i < level)
                    report "PWM ERROR"
                    severity failure;

                -- Kiem tra PPM
                assert (ppm_out = '1') =
                       (i >= position and i < position + 256)
                    report "PPM ERROR"
                    severity failure;

                -- Kiem tra xung dong bo
                assert (frame_sync = '1') = (i < 64)
                    report "SYNC ERROR"
                    severity failure;

            end loop;

            report "PASS: ADC = " & integer'image(level)
                severity note;

        end procedure;

    begin

        -- Reset he thong
        rst <= '1';

        wait for 100 ns;
        wait until falling_edge(clk);

        rst <= '0';

        -- Kiem tra cac muc bien do
        check_frame(0);
        check_frame(1024);
        check_frame(2048);
        check_frame(3072);
        check_frame(4095);

        -- Kiem tra tin hieu dang sin
        for k in sine_samples'range loop
            check_frame(sine_samples(k));
        end loop;

        report "ALL TESTS PASSED"
            severity note;

        finished <= true;

        wait;

    end process;

end Behavioral;
