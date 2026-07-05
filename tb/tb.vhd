library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_top is
end tb_top;

architecture sim of tb_top is

    -- Testbench signals
    signal i_resetn     : std_logic := '0';
    signal i_clk        : std_logic := '0';
    signal i_clk200     : std_logic := '0';

    signal scl_line     : std_logic := 'H';  -- simulate open-drain
    signal sda_line     : std_logic := 'H';
    signal hpa          : std_logic;

    constant CLK_PERIOD     : time := 10 ns; -- 100 MHz
    constant CLK200_PERIOD  : time := 5 ns;  -- 200 MHz
    constant SCL_PERIOD     : time := 10 us; -- ~100 kHz I2C

    component TOP
        Port (
            i_resetn     : in STD_LOGIC;
            i_clk        : in STD_LOGIC;
            hdmi_rx_scl  : inout STD_LOGIC;
            hdmi_rx_sda  : inout STD_LOGIC;
            hdmi_rx_hpa  : out STD_LOGIC
        );
    end component;

begin

    -- Instantiate DUT
    DUT : TOP
        port map (
            i_resetn     => i_resetn,
            i_clk        => i_clk,
            hdmi_rx_scl  => scl_line,
            hdmi_rx_sda  => sda_line,
            hdmi_rx_hpa  => hpa
        );

    -- Generate 100 MHz system clock
    clk_proc : process
    begin
        while true loop
            i_clk <= '0';
            wait for CLK_PERIOD / 2;
            i_clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
    end process;

    -- I2C Master Stimulus Process
    stimulus : process
        procedure i2c_write_byte(byte_val : std_logic_vector(7 downto 0)) is
        begin
            for i in 7 downto 0 loop
                sda_line <= byte_val(i);
                wait for SCL_PERIOD / 2;
                scl_line <= '1';
                wait for SCL_PERIOD / 2;
                scl_line <= '0';
            end loop;

            -- ACK phase
            sda_line <= 'H'; -- release for slave ACK
            wait for SCL_PERIOD / 2;
            scl_line <= '1';
            wait for SCL_PERIOD / 2;
            scl_line <= '0';
        end procedure;

    begin
        -- Initial conditions
        scl_line <= '1';
        sda_line <= '1';
        wait for 100 ns;
        i_resetn <= '1';
        wait for 100 ns;

        -- START condition
        wait for SCL_PERIOD;
        sda_line <= '0';
        wait for SCL_PERIOD / 4;
        scl_line <= '0';

        -- Write EDID address (0xA0 = 0x50 << 1 + write bit)
        i2c_write_byte("10100000");  -- Master write to EDID (address 0x50)

        -- Offset to read from
        i2c_write_byte("00000000");

        -- STOP condition
        wait for SCL_PERIOD / 2;
        sda_line <= '0';
        scl_line <= '1';
        wait for SCL_PERIOD / 2;
        sda_line <= '1';

        wait;  -- hold simulation
    end process;

end sim;
