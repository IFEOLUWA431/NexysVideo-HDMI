----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 06/26/2025 10:28:03 PM
-- Design Name: 
-- Module Name: EDID_I2C - Behavioral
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
library UNISIM;
use UNISIM.VComponents.all;

entity DVI_2_RGB is
    Port (i_resetn         : in STD_LOGIC;
        RefClk           : in STD_LOGIC;
        hdmi_rx_p        : in STD_LOGIC_VECTOR(2 downto 0);
        hdmi_rx_n        : in STD_LOGIC_VECTOR(2 downto 0);
        hdmi_rx_clk_p    : in STD_LOGIC;
        hdmi_rx_clk_n    : in STD_LOGIC;
        SerialClk        : out STD_LOGIC;
        PixelClk         : out STD_LOGIC;
        vid_pData        : out STD_LOGIC_VECTOR(23 downto 0);
        vid_pHsync       : out STD_LOGIC;
        vid_pVsync       : out STD_LOGIC;
        vid_pVDE         : out STD_LOGIC;
        aPixelClkLckd    : out STD_LOGIC;
        pixclk_resetn: in STD_LOGIC
           );
end DVI_2_RGB;

architecture Behavioral of DVI_2_RGB is    
    signal w_SerialClk      : std_logic;
    signal w_PixelClk       : std_logic;
    signal b_phase_locked   : std_logic;
    signal g_phase_locked   : std_logic;
    signal r_phase_locked   : std_logic;
    signal vid_bData        : STD_LOGIC_VECTOR(7 downto 0);
    signal vid_gData        : STD_LOGIC_VECTOR(7 downto 0);
    signal vid_rData        : STD_LOGIC_VECTOR(7 downto 0);
    signal b_vid_pHsync     : std_logic;
    signal b_vid_pVsync     : std_logic;
    signal g_vid_pHsync     : std_logic;
    signal g_vid_pVsync     : std_logic;
    signal r_vid_pHsync     : std_logic;
    signal r_vid_pVsync     : std_logic;
    signal w_vid_pData   : STD_LOGIC_VECTOR(23 downto 0);
    
    begin
 
     -- Instantiate EEPROM Reader
    CLOCK_RECOVERY_inst  : entity work.clock_recovery
        port map (
            RefClk               => RefClk,
            i_resetn            => i_resetn,
            hdmi_rx_clk_p       => hdmi_rx_clk_p,
            hdmi_rx_clk_n       => hdmi_rx_clk_n,
            PixelClk            => w_PixelClk,
            SerialClk           => w_SerialClk,
            aPixelClkLckd       => aPixelClkLckd
        );  
  
    -- Channel 0 (BLUE) - also carries HSYNC and VSYNC during blanking
    decoder_blue_inst : entity work.decoder
    generic map ( kIncludeIDELAYCTRL => true )
        port map (
            RefClk           => RefClk,
            i_resetn        => pixclk_resetn,
            SerialClk       => w_SerialClk,
            PixelClk        => w_PixelClk,
            hdmi_rx_p       => hdmi_rx_p(0),
            hdmi_rx_n       => hdmi_rx_n(0),
            vid_Data       => vid_bData,
            vid_pHsync      => b_vid_pHsync,
            vid_pVsync      => b_vid_pVsync,
            vid_pVDE        => vid_pVDE,
            phase_locked    => b_phase_locked
        );
        
    -- Channel 1 (GREEN)
    decoder_green_inst : entity work.decoder
    generic map ( kIncludeIDELAYCTRL => false )
    port map (
        RefClk           => RefClk,
        i_resetn        => pixclk_resetn,
        SerialClk       => w_SerialClk,
        PixelClk        => w_PixelClk,
        hdmi_rx_p       => hdmi_rx_p(1),
        hdmi_rx_n       => hdmi_rx_n(1),
        vid_Data       => vid_gData,
        vid_pHsync      => g_vid_pHsync,
        vid_pVsync      => g_vid_pVsync,
        vid_pVDE        => open,
        phase_locked    => g_phase_locked
    );
        
    -- Channel 2 (RED)
    decoder_red_inst : entity work.decoder
    generic map ( kIncludeIDELAYCTRL => false )
    port map (
        RefClk           => RefClk,
        i_resetn        => pixclk_resetn,
        SerialClk       => w_SerialClk,
        PixelClk        => w_PixelClk,
        hdmi_rx_p       => hdmi_rx_p(2),
        hdmi_rx_n       => hdmi_rx_n(2),
        vid_Data       => vid_rData,
        vid_pHsync      => r_vid_pHsync,
        vid_pVsync      => r_vid_pVsync,
        vid_pVDE        => open,
        phase_locked    => r_phase_locked
    );
    
    tmds_channel_bonding_inst : entity work.tmds_channel_bonding
    port map (
        i_resetn        => pixclk_resetn,
        PixelClk        => w_PixelClk,
        vid_bData       => vid_bData,
        vid_gData       => vid_gData,
        vid_rData       => vid_rData,
        b_phase_locked  => b_phase_locked,
        g_phase_locked  => g_phase_locked,
        r_phase_locked  => r_phase_locked,
        vid_pData        => w_vid_pData
    );
    
    
--        ila_pixelclk2_wrapper : entity work.ila_pixelclk2_wrapper
--        port map (
--            PixelClk    => w_PixelClk,
--            probe0      => w_vid_pData,
--            probe1(0)   => b_phase_locked,
--            probe2(0)   => g_phase_locked,
--            probe3(0)   => r_phase_locked,
--            probe4      => vid_bData,
--            probe5      => vid_gData,
--            probe6      => vid_rData,
--            probe7(0)   => b_vid_pHsync,
--            probe8(0)   => b_vid_pVsync,
--            probe9(0)   => g_vid_pHsync,
--            probe10(0)  => g_vid_pVsync,
--            probe11(0)  => r_vid_pHsync,
--            probe12(0)  => r_vid_pVsync
--            );
    
vid_pData <= w_vid_pData;

SerialClk <= w_SerialClk;
PixelClk <= w_PixelClk;

end Behavioral;
