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

entity CLOCK_RECOVERY is
    Port ( RefClk            : in STD_LOGIC;
           i_resetn         : in STD_LOGIC;
           hdmi_rx_clk_p    : in STD_LOGIC;
           hdmi_rx_clk_n    : in STD_LOGIC;
           PixelClk         : out STD_LOGIC;
           SerialClk        : out STD_LOGIC;
           aPixelClkLckd    : out STD_LOGIC
           );
end CLOCK_RECOVERY;

architecture Behavioral of CLOCK_RECOVERY is
    
    
    signal tmds_clk : std_logic; -- Clock stability indicator

    
    begin
    
-- IBUFDS: Differential Input Buffer
--         7 Series
-- Xilinx HDL Language Template, version 2025.2

    IBUFDS_inst : IBUFDS
        generic map (
           DIFF_TERM => FALSE, -- Differential Termination
           IBUF_LOW_PWR => TRUE, -- Low power (TRUE) vs. performance (FALSE) setting for referenced I/O standards
           IOSTANDARD => "TMDS_33")
        port map (
            O => tmds_clk,  -- Buffer output
            I => hdmi_rx_clk_p,  -- Diff_p buffer input (connect directly to top-level port)
            IB => hdmi_rx_clk_n -- Diff_n buffer input (connect directly to top-level port)
        );
    
    -- End of IBUFDS_inst instantiation


  -- Clock Wizard Instantiation
    TMDS_Clock_Management_wrapper : entity work.TMDS_Clock_Management_wrapper
        port map (
            i_resetn        => i_resetn,
            tmds_clk        => tmds_clk,        -- Active-low reset input
            PixelClk        => PixelClk, 
            SerialClk       => SerialClk,
            o_locked        => aPixelClkLckd      -- Locked output
    );
        
        

end Behavioral;



