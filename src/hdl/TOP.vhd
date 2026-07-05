----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 06/26/2025 10:28:03 PM
-- Design Name: 
-- Module Name: TOP - Behavioral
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

entity TOP is
    Port( 
        i_resetn      : in STD_LOGIC;
        i_clk         : in STD_LOGIC;
        hdmi_rx_scl   : inout STD_LOGIC;
        hdmi_rx_sda   : inout STD_LOGIC;
        hdmi_rx_hpa   : out STD_LOGIC;
        hdmi_rx_txen  : out STD_LOGIC;
        hdmi_rx_clk_p : in STD_LOGIC;
        hdmi_rx_clk_n : in STD_LOGIC;
        hdmi_rx_n     : in STD_LOGIC_VECTOR(2 downto 0);
        hdmi_rx_p     : in STD_LOGIC_VECTOR(2 downto 0)
    );
end TOP;

architecture Behavioral of TOP is
    
    --  Signal Declarations
    -------------------------------------------------------------------------------
    signal ref_clk               : std_logic; -- Clock stability indicator
    signal o_locked              : std_logic;
    signal refclk_resetn         : std_logic;
    signal pixclk_resetn         : std_logic;
    signal pixclk_resetn_pre     : std_logic;
    
    signal vid_pData             : STD_LOGIC_VECTOR(23 downto 0); -- ISERDES CLKB
    signal vid_pHsync            : std_logic; -- ISERDES CLKDIV
    signal vid_pVsync            : std_logic;
    signal vid_pVDE              : std_logic; -- ISERDES CLKB
    signal aPixelClkLckd         : std_logic; -- ISERDES CLKDIV
    signal SerialClk             : std_logic; -- ISERDES CLKB
    signal PixelClk              : std_logic; -- ISERDES CLKDIV
    signal o_negotiation_done    : std_logic; -- ISERDES CLKDIV

   
      
begin

    clk_wiz_wrapper: entity work.clk_wiz_wrapper
        port map (
            i_clk       => i_clk,
            o_locked    => o_locked,
            ref_clk     => ref_clk
        );
    
    
       -- =========================================================================
    -- Reset domain 1: ref_clk
    --   Async source: the raw button
    --   This is the "primary" synchronised reset that drives anything in
    --   the ref_clk domain (EDID, clk_wiz consumers, etc).
    -- =========================================================================
    reset_sync_refclk : entity work.reset_sync
        port map (
            target_clk   => ref_clk,
            async_resetn => i_resetn,
            sync_resetn  => refclk_resetn
        );
 
    -- =========================================================================
    -- Reset domain 2: PixelClk
    --   Async source: refclk_resetn AND aPixelClkLckd
    --   Hold downstream in reset whenever:
    --     - the button is pressed, OR
    --     - the CLOCK_RECOVERY MMCM is not locked (no valid PixelClk)
    --   This automatically resets the receiver when the HDMI source
    --   disconnects (PixelClk dies -> aPixelClkLckd drops -> reset asserts).
    -- =========================================================================
    pixclk_resetn_pre <= refclk_resetn and aPixelClkLckd;
 
    reset_sync_pixclk : entity work.reset_sync
        port map (
            target_clk   => PixelClk,
            async_resetn => pixclk_resetn_pre,
            sync_resetn  => pixclk_resetn
        );
        
        
        -- Instantiate EEPROM Reader
    EDID_READER_inst  : entity work.EDID_I2C
        port map (
            ref_clk       => i_clk,
            i_resetn    => i_resetn,
            sda         => hdmi_rx_sda,
            scl         => hdmi_rx_scl,
            hpa         => hdmi_rx_hpa,
            o_negotiation_done => o_negotiation_done 
        );
         
    -- Instantiate EEPROM Reader
    DVI_2_RGB_inst  : entity work.DVI_2_RGB
        port map (
            i_resetn        => i_resetn,
            RefClk          => ref_clk,
            hdmi_rx_p       => hdmi_rx_p,
            hdmi_rx_n       => hdmi_rx_n,
            hdmi_rx_clk_p   => hdmi_rx_clk_p,
            hdmi_rx_clk_n   => hdmi_rx_clk_n,
            SerialClk       => SerialClk,
            PixelClk        => PixelClk,   
            vid_pData       => vid_pData,
            vid_pHsync      => vid_pHsync,
            vid_pVsync      => vid_pVsync,
            vid_pVDE        => vid_pVDE,
            aPixelClkLckd   => aPixelClkLckd,
            pixclk_resetn   => pixclk_resetn
        );
        
        

    process(i_clk)
    begin
        if rising_edge(i_clk) then
            if i_resetn = '0' then
                hdmi_rx_txen <= '0';

            else
                hdmi_rx_txen <= '1';
            end if;
        end if;
    end process;
 
end Behavioral;
