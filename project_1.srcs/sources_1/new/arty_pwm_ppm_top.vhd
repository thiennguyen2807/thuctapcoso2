
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library UNISIM;
use UNISIM.VCOMPONENTS.ALL;

entity arty_pwm_ppm_top is

    Port (
        clk100mhz  : in STD_LOGIC;
        btn0       : in STD_LOGIC;
        sw         : in STD_LOGIC_VECTOR(3 downto 0);

        vaux4_p    : in STD_LOGIC;
        vaux4_n    : in STD_LOGIC;

        led        : out STD_LOGIC_VECTOR(3 downto 0);

        pwm_out    : out STD_LOGIC;
        ppm_out    : out STD_LOGIC;
        frame_sync : out STD_LOGIC
    );

end arty_pwm_ppm_top;

architecture Behavioral of arty_pwm_ppm_top is

    signal rst_meta : STD_LOGIC := '0';
    signal rst      : STD_LOGIC := '0';

    signal sw_meta : STD_LOGIC_VECTOR(3 downto 0)
                     := (others => '0');

    signal sw_sync : STD_LOGIC_VECTOR(3 downto 0)
                     := (others => '0');

    attribute ASYNC_REG : string;

    attribute ASYNC_REG of rst_meta, rst,
        sw_meta, sw_sync : signal is "TRUE";

    signal adc_eoc  : STD_LOGIC;
    signal adc_den  : STD_LOGIC;
    signal adc_drdy : STD_LOGIC;

    signal adc_channel : STD_LOGIC_VECTOR(4 downto 0);
    signal adc_data    : STD_LOGIC_VECTOR(15 downto 0);

    signal aux_p : STD_LOGIC_VECTOR(15 downto 0);
    signal aux_n : STD_LOGIC_VECTOR(15 downto 0);

    signal adc_sample : STD_LOGIC_VECTOR(11 downto 0)
                        := (others => '0');

    signal selected_sample : STD_LOGIC_VECTOR(11 downto 0);

begin

    -- Dong bo nut nhan va switch
    process(clk100mhz)
    begin

        if rising_edge(clk100mhz) then

            rst_meta <= btn0;
            rst      <= rst_meta;

            sw_meta <= sw;
            sw_sync <= sw_meta;

        end if;

    end process;

    -- Kenh analog A0
    aux_p <= (4 => vaux4_p, others => '0');
    aux_n <= (4 => vaux4_n, others => '0');

    adc_den <= adc_eoc when adc_channel = "10100"
               else '0';

    -- Khoi XADC 12 bit
    XADC_inst : XADC

        generic map (

            INIT_40 => X"0114",
            INIT_41 => X"30F0",
            INIT_42 => X"0800",

            SIM_DEVICE => "7SERIES"

        )

        port map (

            DCLK      => clk100mhz,
            RESET     => rst,

            CONVST    => '0',
            CONVSTCLK => '0',

            DADDR     => "0010100",
            DEN       => adc_den,

            DI        => (others => '0'),
            DWE       => '0',

            DO        => adc_data,
            DRDY      => adc_drdy,

            EOC       => adc_eoc,
            CHANNEL   => adc_channel,

            BUSY      => open,
            EOS       => open,
            ALM       => open,
            OT        => open,

            JTAGBUSY     => open,
            JTAGLOCKED   => open,
            JTAGMODIFIED => open,

            MUXADDR => open,

            VP => '0',
            VN => '0',

            VAUXP => aux_p,
            VAUXN => aux_n

        );

    -- Doc du lieu ADC
    process(clk100mhz)
    begin

        if rising_edge(clk100mhz) then

            if rst = '1' then

                adc_sample <= (others => '0');

            elsif adc_drdy = '1' then

                adc_sample <= adc_data(15 downto 4);

            end if;

        end if;

    end process;

    -- SW3 = 0: Su dung switch
    -- SW3 = 1: Su dung tin hieu analog A0

    selected_sample <=
        std_logic_vector(
            to_unsigned(
                to_integer(unsigned(sw_sync(2 downto 0)))
                * 585, 12
            )
        )

        when sw_sync(3) = '0'
        else adc_sample;

    -- Khoi dieu che PWM va PPM
    Modulator : entity work.pwm_ppm_core

        port map (

            clk        => clk100mhz,
            rst        => rst,
            sample_in  => selected_sample,

            pwm_out    => pwm_out,
            ppm_out    => ppm_out,
            frame_sync => frame_sync

        );

    -- Hien thi gia tri mau tren LED
    led <= selected_sample(11 downto 8);

end Behavioral;
