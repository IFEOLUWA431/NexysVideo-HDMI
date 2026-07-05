----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 16.06.2026 13:16:42
-- Design Name: 
-- Module Name: TMDS_PERIOD_COUNTER - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VComponents.all;
use work.DVI_Constants.ALL;
use IEEE.NUMERIC_STD.ALL; 

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity tmds_period_counter is
    Port ( i_resetn : in STD_LOGIC;
           PixelClk : in STD_LOGIC;
           phase_locked : in STD_LOGIC;
           ten_bit_data : in STD_LOGIC_VECTOR (9 downto 0);
           eight_bit_data :in STD_LOGIC_VECTOR (7 downto 0)
           );
end tmds_period_counter;

architecture Behavioral of tmds_period_counter is
 
    -- Classification of current cycle
    type period_t is (
        PERIOD_CTL0,
        PERIOD_CTL1,
        PERIOD_CTL2,
        PERIOD_CTL3,
        PERIOD_VID_GUARD,
        PERIOD_DATA_GUARD,
        PERIOD_PIXEL
    );
    signal current_period : period_t;
    signal last_period    : period_t := PERIOD_CTL0;
 
    -- Current run length: how many consecutive cycles of current period type
    signal current_count : unsigned(19 downto 0) := (others => '0');
 
    -- Last observed run length per type (captured when type changes)
    signal last_ctl0_run       : unsigned(19 downto 0) := (others => '0');
    signal last_ctl1_run       : unsigned(19 downto 0) := (others => '0');
    signal last_ctl2_run       : unsigned(19 downto 0) := (others => '0');
    signal last_ctl3_run       : unsigned(19 downto 0) := (others => '0');
    signal last_vid_guard_run  : unsigned(19 downto 0) := (others => '0');
    signal last_data_guard_run : unsigned(19 downto 0) := (others => '0');
    signal last_pixel_run      : unsigned(19 downto 0) := (others => '0');
 
    -- Convert current_period to 4-bit code for ILA display
    signal period_dbg : std_logic_vector(3 downto 0);
    signal last_period_dbg : std_logic_vector(3 downto 0);
 
    attribute MARK_DEBUG : string;
    attribute MARK_DEBUG of current_count       : signal is "TRUE";
    attribute MARK_DEBUG of last_ctl0_run       : signal is "TRUE";
    attribute MARK_DEBUG of last_ctl1_run       : signal is "TRUE";
    attribute MARK_DEBUG of last_ctl2_run       : signal is "TRUE";
    attribute MARK_DEBUG of last_ctl3_run       : signal is "TRUE";
    attribute MARK_DEBUG of last_vid_guard_run  : signal is "TRUE";
    attribute MARK_DEBUG of last_data_guard_run : signal is "TRUE";
    attribute MARK_DEBUG of last_pixel_run      : signal is "TRUE";
 
begin
 
    -- =========================================================================
    -- Combinational classification
    -- =========================================================================
    current_period <=
        PERIOD_CTL0       when ten_bit_data = kCtlTkn0 else
        PERIOD_CTL1       when ten_bit_data = kCtlTkn1 else
        PERIOD_CTL2       when ten_bit_data = kCtlTkn2 else
        PERIOD_CTL3       when ten_bit_data = kCtlTkn3 else
        PERIOD_VID_GUARD  when (ten_bit_data = kVidGuardBR or ten_bit_data = kVidGuardG) else
        PERIOD_DATA_GUARD when (ten_bit_data = kDataGuardB_HS0_VS0 or
                                ten_bit_data = kDataGuardB_HS1_VS0 or
                                ten_bit_data = kDataGuardB_HS0_VS1 or
                                ten_bit_data = kDataGuardB_HS1_VS1) else
        PERIOD_PIXEL;
 
    with current_period select period_dbg <=
        "0000" when PERIOD_CTL0,
        "0001" when PERIOD_CTL1,
        "0010" when PERIOD_CTL2,
        "0011" when PERIOD_CTL3,
        "0100" when PERIOD_VID_GUARD,
        "0101" when PERIOD_DATA_GUARD,
        "0110" when PERIOD_PIXEL,
        "1111" when others;
 
    with last_period select last_period_dbg <=
        "0000" when PERIOD_CTL0,
        "0001" when PERIOD_CTL1,
        "0010" when PERIOD_CTL2,
        "0011" when PERIOD_CTL3,
        "0100" when PERIOD_VID_GUARD,
        "0101" when PERIOD_DATA_GUARD,
        "0110" when PERIOD_PIXEL,
        "1111" when others;
 
    -- =========================================================================
    -- Run-length tracking
    -- =========================================================================
    process(PixelClk)
    begin
        if rising_edge(PixelClk) then
            if i_resetn = '0' or phase_locked = '0' then
                current_count       <= (others => '0');
                last_period         <= PERIOD_CTL0;
                last_ctl0_run       <= (others => '0');
                last_ctl1_run       <= (others => '0');
                last_ctl2_run       <= (others => '0');
                last_ctl3_run       <= (others => '0');
                last_vid_guard_run  <= (others => '0');
                last_data_guard_run <= (others => '0');
                last_pixel_run      <= (others => '0');
 
            else
                if current_period = last_period then
                    -- Same type as previous cycle: extend current run
                    if current_count /= x"FFFFF" then
                        current_count <= current_count + 1;
                    end if;
 
                else
                    -- Type changed: capture the just-ended run length to
                    -- the appropriate "last_*_run" register, then reset
                    -- the counter for the new run
                    case last_period is
                        when PERIOD_CTL0       => last_ctl0_run       <= current_count + 1;
                        when PERIOD_CTL1       => last_ctl1_run       <= current_count + 1;
                        when PERIOD_CTL2       => last_ctl2_run       <= current_count + 1;
                        when PERIOD_CTL3       => last_ctl3_run       <= current_count + 1;
                        when PERIOD_VID_GUARD  => last_vid_guard_run  <= current_count + 1;
                        when PERIOD_DATA_GUARD => last_data_guard_run <= current_count + 1;
                        when PERIOD_PIXEL      => last_pixel_run      <= current_count + 1;
                    end case;
 
                    -- Start new run
                    current_count <= (others => '0');
                    last_period   <= current_period;
                end if;
            end if;
        end if;
    end process;
 
    -- =========================================================================
    -- ILA wrapper
    -- =========================================================================
    ila_period_counter_wrapper : entity work.ila_period_counter_wrapper
        port map (
            PixelClk => PixelClk,
            probe0   => std_logic_vector(current_count),
            probe1   => std_logic_vector(last_ctl0_run),
            probe2   => std_logic_vector(last_ctl1_run),
            probe3   => std_logic_vector(last_ctl2_run),
            probe4   => std_logic_vector(last_ctl3_run),
            probe5   => std_logic_vector(last_vid_guard_run),
            probe6   => std_logic_vector(last_data_guard_run),
            probe7   => std_logic_vector(last_pixel_run),
            probe8   => period_dbg,
            probe9   => last_period_dbg,
            probe10  => ten_bit_data,
            probe11   => eight_bit_data
        );
 
end Behavioral;
