----------------------------------------------------------------------------------
-- Package: DVI_Constants
-- TMDS control tokens and HDMI guard band patterns used by the receiver.
--
-- Note on bit ordering: bit 0 is the FIRST bit received on the wire.
-- All values listed as the 10-bit pattern in receive order, MSB-first
-- in the std_logic_vector but bit 0 is the first-transmitted bit.
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

package DVI_Constants is

    -- =====================================================================
    -- TMDS Control Tokens
    -- Sent during blanking. HSYNC = bit C0, VSYNC = bit C1.
    -- During DVI mode, only blue carries meaningful sync; green and red
    -- always send kCtlTkn0.
    -- =====================================================================
    constant kCtlTkn0 : std_logic_vector(9 downto 0) := "1101010100"; -- 0x354  HSYNC=0 VSYNC=0
    constant kCtlTkn1 : std_logic_vector(9 downto 0) := "0010101011"; -- 0x0AB  HSYNC=1 VSYNC=0
    constant kCtlTkn2 : std_logic_vector(9 downto 0) := "0101010100"; -- 0x154  HSYNC=0 VSYNC=1
    constant kCtlTkn3 : std_logic_vector(9 downto 0) := "1010101011"; -- 0x2AB  HSYNC=1 VSYNC=1

    -- =====================================================================
    -- Video Guard Band Patterns (2 cycles, brackets active video)
    --
    --   Channel 0 (Blue):  kVidGuardBR  = 0x2CC
    --   Channel 1 (Green): kVidGuardG   = 0x133
    --   Channel 2 (Red):   kVidGuardBR  = 0x2CC
    --
    -- Detecting either pattern catches the video guard band on any channel.
    -- =====================================================================
    constant kVidGuardBR : std_logic_vector(9 downto 0) := "1011001100"; -- 0x2CC (blue and red)
    constant kVidGuardG  : std_logic_vector(9 downto 0) := "0100110011"; -- 0x133 (green)

    -- Legacy aliases (kept for compatibility with older code)
    constant kGuardBand0 : std_logic_vector(9 downto 0) := kVidGuardBR;  -- 0x2CC
    constant kGuardBand1 : std_logic_vector(9 downto 0) := kVidGuardG;   -- 0x133

    -- =====================================================================
    -- Data Island Guard Band Patterns (2 cycles, brackets audio packets)
    --
    --   Channel 0 (Blue):  TERC4 encoding of {HSYNC, VSYNC, 1, 1}
    --                      4 different patterns depending on sync state
    --   Channel 1 (Green): kDataGuardGR = 0x133 (same as green video guard)
    --   Channel 2 (Red):   kDataGuardGR = 0x133
    --
    -- Green's data guard band uses the same pattern as its video guard band,
    -- so kVidGuardG already detects it. Red's data guard uses 0x133 too,
    -- different from its 0x2CC video guard.
    -- =====================================================================
    constant kDataGuardGR : std_logic_vector(9 downto 0) := "0100110011"; -- 0x133 (green and red)

    -- Blue data island guard band: TERC4 encoded {HSYNC, VSYNC, 1, 1}
    -- These appear at data island boundaries; HSYNC/VSYNC indicate
    -- the current sync state at that moment.
    constant kDataGuardB_HS0_VS0 : std_logic_vector(9 downto 0) := "1011100010"; -- HS=0, VS=0
    constant kDataGuardB_HS1_VS0 : std_logic_vector(9 downto 0) := "1011000110"; -- HS=1, VS=0
    constant kDataGuardB_HS0_VS1 : std_logic_vector(9 downto 0) := "0100111100"; -- HS=0, VS=1
    constant kDataGuardB_HS1_VS1 : std_logic_vector(9 downto 0) := "1100011100"; -- HS=1, VS=1

end package DVI_Constants;

package body DVI_Constants is
end package body DVI_Constants;