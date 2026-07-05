library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.DVI_Constants.ALL;

-- Simplest possible alignment testbench.
-- Streams valid control tokens forever, but:
--   * starts the stream MID-WORD (START_BIT_SHIFT) -> framing is wrong
--     -> your FSM MUST use BITSLIP to lock
--   * shifts data vs clock (DATA_PHASE_OFFSET)      -> sampling point off
--     -> your FSM MUST use IDELAY taps to find the eye
--
-- SIM SPEED: in tmds_align, temporarily set the generic default
--   NO_TOKEN_TIMEOUT to 300 (restore 5000 for hardware!).
--   Every "bad" tap costs one timeout, so 5000 -> ~16 ms sim,
--   300 -> ~1 ms sim. Lock typically lands well before 1 ms.
--
-- Watch: DUT/token_locked, DUT/BITSLIP, DUT/IDLY_CNT, DUT/IDLY_LD,
--        DUT/ten_bit_data, DUT/tmds_align_inst/state,
--        DUT/tmds_align_inst/eye_start_tap, .../eye_end_tap

entity tb_alignment is
end tb_alignment;

architecture sim of tb_alignment is

    -- ============ tune these ============
    constant DATA_PHASE_OFFSET : time    := 0.43 ns; -- data vs clock phase
    constant START_BIT_SHIFT   : integer := 3;       -- 1..9 = wrong framing at start
    -- ====================================

    constant PIXEL_PERIOD  : time := 10 ns;  -- 100 MHz, 10 ns per word
    constant SERIAL_PERIOD : time := 2 ns;   -- 500 MHz, DDR -> 1 ns per bit
    constant BIT_PERIOD    : time := 1 ns;
    constant REF_PERIOD    : time := 5 ns;   -- 200 MHz for IDELAYCTRL

    signal RefClk    : std_logic := '0';
    signal PixelClk  : std_logic := '0';
    signal SerialClk : std_logic := '0';
    signal i_resetn  : std_logic := '0';

    signal hdmi_serial : std_logic := '0';
    signal hdmi_rx_p   : std_logic;
    signal hdmi_rx_n   : std_logic;

begin

    RefClk    <= not RefClk    after REF_PERIOD/2;
    PixelClk  <= not PixelClk  after PIXEL_PERIOD/2;
    SerialClk <= not SerialClk after SERIAL_PERIOD/2;

    hdmi_rx_p <= hdmi_serial;
    hdmi_rx_n <= not hdmi_serial;

    -- Valid token stream forever, LSB first. The FIRST word is sent
    -- starting from bit START_BIT_SHIFT, so the word boundary the
    -- ISERDES sees is wrong by that many bits -> forces bitslips.
    serial_gen : process
        constant word : std_logic_vector(9 downto 0) := kCtlTkn0;
    begin
        wait for DATA_PHASE_OFFSET;

        for i in START_BIT_SHIFT to 9 loop      -- partial first word
            hdmi_serial <= word(i);
            wait for BIT_PERIOD;
        end loop;

        loop                                     -- then whole words forever
            for i in 0 to 9 loop
                hdmi_serial <= word(i);
                wait for BIT_PERIOD;
            end loop;
        end loop;
    end process;

    DUT : entity work.DECODER
        port map (
            i_resetn   => i_resetn,
            RefClk     => RefClk,
            SerialClk  => SerialClk,
            PixelClk   => PixelClk,
            hdmi_rx_p  => hdmi_rx_p,
            hdmi_rx_n  => hdmi_rx_n,
            vid_pData  => open,
            vid_pHsync => open,
            vid_pVsync => open,
            vid_pVDE   => open);

    stim : process
    begin
        i_resetn <= '0';
        wait for 2 us;      -- let IDELAYCTRL calibrate
        i_resetn <= '1';
        wait;               -- run ~1-2 ms, watch token_locked go high
    end process;

end sim;