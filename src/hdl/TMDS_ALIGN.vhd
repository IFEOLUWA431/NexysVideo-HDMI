library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use work.DVI_Constants.ALL;

-- HDMI TMDS alignment, BITSLIP ONLY.
--
-- At the current framing, wait for a run of CTL_REQUIRED consecutive
-- control tokens.
--   run completed -> framing correct -> LOCKED
--   timeout       -> framing wrong   -> pulse BITSLIP, try again

entity tmds_align is
    Generic (
        CTL_REQUIRED      : integer := 128;   -- consecutive tokens = framing good
        NO_TOKEN_TIMEOUT  : integer := 100000;   -- cycles per framing (> 1 video line on HW: use 5000)
        LOCK_LOSS_TIMEOUT : integer := 2500000; -- tokens gone this long when locked = relock
        BITSLIP_SETTLE    : integer := 3      -- ISERDESE2: 3 CLKDIV cycles after bitslip
    );
    Port (
        i_resetn                    : in  STD_LOGIC;
        PixelClk                    : in  STD_LOGIC;
        ten_bit_data                : in  STD_LOGIC_VECTOR(9 downto 0);
        -- Bitslip -> deserialiser
        bitslip                     : out STD_LOGIC;
        -- Status
        phase_locked                : out STD_LOGIC;
        phase_rst                   : in  STD_LOGIC;
        active_data                 :out  STD_LOGIC
    );
end tmds_align;

architecture Behavioral of tmds_align is

    type state_t is (
        SEARCH_TOKEN,   -- count token run at this framing (timeout)
        DO_BITSLIP,     -- pulse BITSLIP once
        BITSLIP_WAIT,   -- ISERDES settle, then search again
        LOCKED          -- framing correct; watch for loss of lock
    );
    signal state : state_t := SEARCH_TOKEN;

    signal token_found_in_bitstream : std_logic;
    signal token_count : integer range 0 to 255 := 0;

    -- bitslip position (0..9, debug/visibility only)
    signal bitslip_count : integer range 0 to 9 := 0;

    -- timing
    signal wait_count              : integer range 0 to 15 := 0;
    signal search_number_of_cycles : integer range 0 to NO_TOKEN_TIMEOUT := 0;
    signal loss_count              : integer range 0 to LOCK_LOSS_TIMEOUT := 0;

    -- internal copies of pulse outputs
    signal bitslip_i      : std_logic := '0';
    signal phase_locked_i : std_logic := '0';

    -- How many times lock has been lost since reset (saturating)
    signal lock_loss_count : integer range 0 to 65535 := 0;

    attribute MARK_DEBUG : string;
    attribute MARK_DEBUG of lock_loss_count : signal is "TRUE";

    signal state_dbg            : std_logic_vector(3 downto 0);
    signal token_count_dbg      : std_logic_vector(7 downto 0);
    signal bitslip_count_dbg    : std_logic_vector(3 downto 0);
    signal lock_loss_count_dbg  : std_logic_vector(15 downto 0);

    attribute MARK_DEBUG of state         : signal is "TRUE";
    attribute MARK_DEBUG of token_count   : signal is "TRUE";
    attribute MARK_DEBUG of bitslip_count : signal is "TRUE";

begin

    bitslip      <= bitslip_i;
    phase_locked <= phase_locked_i;

    token_count_dbg     <= std_logic_vector(to_unsigned(token_count, 8));
    bitslip_count_dbg   <= std_logic_vector(to_unsigned(bitslip_count, 4));
    lock_loss_count_dbg <= std_logic_vector(to_unsigned(lock_loss_count, 16));
    
    
    active_data <= (not token_found_in_bitstream) and phase_locked_i;
    token_found_in_bitstream <= '1' when
        ten_bit_data = kCtlTkn0 or
        ten_bit_data = kCtlTkn1 or
        ten_bit_data = kCtlTkn2 or
        ten_bit_data = kCtlTkn3
    else '0';

    with state select
        state_dbg <= "0000" when SEARCH_TOKEN,
                     "0001" when DO_BITSLIP,
                     "0010" when BITSLIP_WAIT,
                     "0011" when LOCKED,
                     "1111" when others;

--    ila_pixelclk_wrapper : entity work.ila_pixelclk_wrapper
--        port map (
--            PixelClk    => PixelClk,
--            probe0      => state_dbg,
--            probe1(0)   => token_found_in_bitstream,
--            probe2      => token_count_dbg,
--            probe3(0)   => phase_locked_i,
--            probe4(0)   => bitslip_i,
--            probe5      => ten_bit_data,
--            probe6      => bitslip_count_dbg,
--            probe7      => lock_loss_count_dbg
--            );

    process(PixelClk)
    begin
        if rising_edge(PixelClk) then

            -- default: pulse lasts exactly one cycle
            bitslip_i <= '0';

            if i_resetn = '0' or phase_rst = '1' then
                state                   <= SEARCH_TOKEN;
                token_count             <= 0;
                wait_count              <= 0;
                search_number_of_cycles <= 0;
                loss_count              <= 0;
                phase_locked_i          <= '0';
                bitslip_count           <= 0;
                lock_loss_count         <= 0;

            else
                case state is

                    -- Wait at this framing for a clean run of tokens.
                    -- Run completed -> LOCKED. Timeout -> wrong framing.
                    when SEARCH_TOKEN =>
                        if token_found_in_bitstream = '1' then
                            if token_count = CTL_REQUIRED - 1 then
                                token_count             <= 0;
                                search_number_of_cycles <= 0;
                                loss_count              <= 0;
                                phase_locked_i          <= '1';
                                state                   <= LOCKED;
                            else
                                token_count <= token_count + 1;
                            end if;
                        else
                            token_count <= 0;   -- enforce *consecutive* tokens
                            if search_number_of_cycles = NO_TOKEN_TIMEOUT then
                                search_number_of_cycles <= 0;
                                state <= DO_BITSLIP;
                            else
                                search_number_of_cycles <= search_number_of_cycles + 1;
                            end if;
                        end if;

                    -- Rotate the ISERDES framing by one bit
                    when DO_BITSLIP =>
                        bitslip_i <= '1';
                        if bitslip_count = 9 then
                            bitslip_count <= 0;
                        else
                            bitslip_count <= bitslip_count + 1;
                        end if;
                        wait_count <= 0;
                        state      <= BITSLIP_WAIT;

                    when BITSLIP_WAIT =>
                        if wait_count = BITSLIP_SETTLE then
                            wait_count              <= 0;
                            token_count             <= 0;
                            search_number_of_cycles <= 0;
                            state                   <= SEARCH_TOKEN;
                        else
                            wait_count <= wait_count + 1;
                        end if;

                    -- Locked. Tokens vanish during active video - fine.
                    -- Only relock if gone for LOCK_LOSS_TIMEOUT.
                    when LOCKED =>
                        phase_locked_i <= '1';
                        if token_found_in_bitstream = '1' then
                            loss_count <= 0;
                        elsif loss_count = LOCK_LOSS_TIMEOUT then
                            loss_count     <= 0;
                            phase_locked_i <= '0';
                            if lock_loss_count /= 65535 then    -- saturate, don't wrap
                                lock_loss_count <= lock_loss_count + 1;
                            end if;
                            state          <= DO_BITSLIP;
                        else
                            loss_count <= loss_count + 1;
                        end if;

                end case;
            end if;
        end if;
    end process;

end Behavioral;