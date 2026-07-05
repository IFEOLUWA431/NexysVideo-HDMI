----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 
-- Design Name: 
-- Module Name: 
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

entity DECODER is
    Generic (
        kIncludeIDELAYCTRL : boolean := true
    );
    Port ( i_resetn         : in STD_LOGIC;
           RefClk           : in STD_LOGIC;
           SerialClk        : in STD_LOGIC;
           PixelClk         : in STD_LOGIC;
           hdmi_rx_p        : in STD_LOGIC;
           hdmi_rx_n        : in STD_LOGIC;
           vid_Data        : out STD_LOGIC_VECTOR(7 downto 0);
           vid_pHsync       : out STD_LOGIC;
           vid_pVsync       : out STD_LOGIC;
           vid_pVDE         : out STD_LOGIC;
           phase_locked     : out STD_LOGIC
           );
end DECODER;

architecture Behavioral of DECODER is 

    signal BITSLIP : std_logic;
    signal ten_bit_data   : STD_LOGIC_VECTOR(9 downto 0);
    signal eight_bit_data   : STD_LOGIC_VECTOR(7 downto 0);
    signal ten_bit_data_ff1 : STD_LOGIC_VECTOR(9 downto 0);
    signal ten_bit_data_ff2 : STD_LOGIC_VECTOR(9 downto 0);
    signal ten_bit_data_source : STD_LOGIC_VECTOR(9 downto 0);
    
    attribute MARK_DEBUG : string;
    attribute MARK_DEBUG of ten_bit_data_ff2 : signal is "TRUE";
    attribute MARK_DEBUG of BITSLIP : signal is "TRUE";
    

    
        -- delay compensation path (phase_align -> deserialiser)
    signal IDLY_CE  : std_logic;
    signal IDLY_INC : std_logic;
    signal IDLY_CNT : std_logic_vector(4 downto 0);
    signal IDLY_LD  : std_logic;
    signal active_data  : std_logic;
    
    
    
    -- handshake between the two aligners
    signal delay_centered : std_logic;  -- phase_align -> word_align
    signal taps_exhausted : std_logic;  -- phase_align -> word_align
    signal phase_rst      : std_logic;  -- word_align  -> phase_align
 
    signal w_phase_locked : std_logic;
    signal ctrl_word : std_logic_vector(1 downto 0);
 
begin

    phase_locked <= w_phase_locked;
-- IBUFDS: Differential Input Buffer
--         7 Series
-- Xilinx HDL Language Template, version 2025.2

    ila_refclk_wrapper : entity work.ila_refclk_wrapper
        port map (
            RefClk => RefClk,
            probe0 => ten_bit_data_ff2 
        );
  
    process(RefClk)
    begin
        if rising_edge(RefClk) then
            ten_bit_data_ff1 <= ten_bit_data_source;
            ten_bit_data_ff2 <= ten_bit_data_ff1;
            
        end if;
    end process;

    process(PixelClk)
    begin
        if rising_edge(PixelClk) then
            ten_bit_data_source <= ten_bit_data;
      
        end if;
    end process;

    deserialiser_1_to_10_inst : entity work.deserialiser_1_to_10
    generic map (
        kIncludeIDELAYCTRL => kIncludeIDELAYCTRL
    )
        port map (
            i_resetn     => i_resetn,
            RefClk       => RefClk,
            SerialClk    => SerialClk,
            PixelClk     => PixelClk,
            hdmi_rx_p    => hdmi_rx_p,
            hdmi_rx_n    => hdmi_rx_n,
            ten_bit_data => ten_bit_data,
            BITSLIP      => BITSLIP
        );


        
    -- Bitslip-only aligner: finds the 10-bit word boundary
    tmds_align_inst : entity work.tmds_align
        port map (
            i_resetn     => i_resetn,
            PixelClk     => PixelClk,
            ten_bit_data => ten_bit_data,
            bitslip      => BITSLIP,
            phase_locked => w_phase_locked,
            phase_rst    => '0',
            active_data => active_data
        );
        
        
    tmds_10b_8b_decode_inst : entity work.tmds_10b_8b_decode
        port map (
            i_resetn        => i_resetn,
            PixelClk        => PixelClk,
            ten_bit_data    => ten_bit_data,
            eight_bit_data  => eight_bit_data,
            phase_locked    => w_phase_locked,
            active_data     => active_data,
            ctrl_word       => ctrl_word
        );
        
        
    vid_Data   <= eight_bit_data;
    vid_pHsync <= ctrl_word(0);
    vid_pVsync <= ctrl_word(1);
    vid_pVDE   <= active_data;

         -- Inside DECODER.vhd, alongside the other instantiations:
    tmds_period_counter_inst : entity work.tmds_period_counter
        port map (
            i_resetn     => i_resetn,
            PixelClk     => PixelClk,
            phase_locked => w_phase_locked,
            ten_bit_data => ten_bit_data,
            eight_bit_data  => eight_bit_data
        );


end Behavioral;
