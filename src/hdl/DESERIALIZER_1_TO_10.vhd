library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VComponents.all;

-- Bitslip-only receive path: the IDELAYE2 is FIXED at tap 0
-- (no runtime delay control), the ISERDESE2 framing is adjusted
-- by BITSLIP from tmds_align.

entity deserialiser_1_to_10 is
    Generic (
        kIncludeIDELAYCTRL : boolean := true
    );
    Port ( i_resetn     : in  STD_LOGIC;
           RefClk       : in  STD_LOGIC;
           SerialClk    : in  STD_LOGIC;
           PixelClk     : in  STD_LOGIC;
           hdmi_rx_p    : in  STD_LOGIC;
           hdmi_rx_n    : in  STD_LOGIC;
           BITSLIP      : in  STD_LOGIC;
           ten_bit_data : out STD_LOGIC_VECTOR(9 downto 0)
           );
end deserialiser_1_to_10;

architecture Behavioral of deserialiser_1_to_10 is

    signal hdmi_rx         : std_logic;
    signal reset           : std_logic;
    signal CLKB            : std_logic;
    signal RDY             : std_logic;
    signal hdmi_rx_delayed : std_logic;
    signal shift1          : std_logic;
    signal shift2          : std_logic;

begin

    reset <= not i_resetn;
    CLKB  <= not SerialClk;

    IBUFDS_inst : IBUFDS
        generic map (
            DIFF_TERM    => FALSE,
            IBUF_LOW_PWR => TRUE,
            IOSTANDARD   => "TMDS_33")
        port map (
            O  => hdmi_rx,
            I  => hdmi_rx_p,
            IB => hdmi_rx_n);

    IDELAYCTRL_gen : if kIncludeIDELAYCTRL generate
        IDELAYCTRL_inst : IDELAYCTRL
            port map (
                RDY    => RDY,
                REFCLK => RefClk,
                RST    => reset);
    end generate;

    -- FIXED: no runtime control, permanently at IDELAY_VALUE
    IDELAYE2_inst : IDELAYE2
        generic map (
            CINVCTRL_SEL          => "FALSE",
            DELAY_SRC             => "IDATAIN",
            HIGH_PERFORMANCE_MODE => "FALSE",
            IDELAY_TYPE           => "FIXED",
            IDELAY_VALUE          => 0,
            PIPE_SEL              => "FALSE",
            REFCLK_FREQUENCY      => 200.0,
            SIGNAL_PATTERN        => "DATA")
        port map (
            CNTVALUEOUT => open,
            DATAOUT     => hdmi_rx_delayed,
            C           => '0',
            CE          => '0',
            CINVCTRL    => '0',
            CNTVALUEIN  => "00000",
            DATAIN      => '0',
            IDATAIN     => hdmi_rx,
            INC         => '0',
            LD          => '0',
            LDPIPEEN    => '0',
            REGRST      => '0');

    ISERDESE2_MASTER_inst : ISERDESE2
        generic map (
            DATA_RATE => "DDR", DATA_WIDTH => 10,
            DYN_CLKDIV_INV_EN => "FALSE", DYN_CLK_INV_EN => "FALSE",
            INIT_Q1 => '0', INIT_Q2 => '0', INIT_Q3 => '0', INIT_Q4 => '0',
            INTERFACE_TYPE => "NETWORKING", IOBDELAY => "IFD",
            NUM_CE => 2, OFB_USED => "FALSE", SERDES_MODE => "MASTER",
            SRVAL_Q1 => '0', SRVAL_Q2 => '0', SRVAL_Q3 => '0', SRVAL_Q4 => '0')
        port map (
            O => open,
            Q1 => ten_bit_data(0), Q2 => ten_bit_data(1),
            Q3 => ten_bit_data(2), Q4 => ten_bit_data(3),
            Q5 => ten_bit_data(4), Q6 => ten_bit_data(5),
            Q7 => ten_bit_data(6), Q8 => ten_bit_data(7),
            SHIFTOUT1 => shift1, SHIFTOUT2 => shift2,
            BITSLIP => BITSLIP,
            CE1 => '1', CE2 => '1', CLKDIVP => '0',
            CLK => SerialClk, CLKB => CLKB, CLKDIV => PixelClk, OCLK => '0',
            DYNCLKDIVSEL => '0', DYNCLKSEL => '0',
            D => '0', DDLY => hdmi_rx_delayed, OFB => '0', OCLKB => '0',
            RST => reset,
            SHIFTIN1 => '0', SHIFTIN2 => '0');

    ISERDESE2_SLAVE_inst : ISERDESE2
        generic map (
            DATA_RATE => "DDR", DATA_WIDTH => 10,
            DYN_CLKDIV_INV_EN => "FALSE", DYN_CLK_INV_EN => "FALSE",
            INIT_Q1 => '0', INIT_Q2 => '0', INIT_Q3 => '0', INIT_Q4 => '0',
            INTERFACE_TYPE => "NETWORKING", IOBDELAY => "IFD",
            NUM_CE => 2, OFB_USED => "FALSE", SERDES_MODE => "SLAVE",
            SRVAL_Q1 => '0', SRVAL_Q2 => '0', SRVAL_Q3 => '0', SRVAL_Q4 => '0')
        port map (
            O => open,
            Q1 => open, Q2 => open,
            Q3 => ten_bit_data(8), Q4 => ten_bit_data(9),
            Q5 => open, Q6 => open, Q7 => open, Q8 => open,
            SHIFTOUT1 => open, SHIFTOUT2 => open,
            BITSLIP => BITSLIP,
            CE1 => '1', CE2 => '1', CLKDIVP => '0',
            CLK => SerialClk, CLKB => CLKB, CLKDIV => PixelClk, OCLK => '0',
            DYNCLKDIVSEL => '0', DYNCLKSEL => '0',
            D => '0', DDLY => '0', OFB => '0', OCLKB => '0',
            RST => reset,
            SHIFTIN1 => shift1, SHIFTIN2 => shift2);

end Behavioral;