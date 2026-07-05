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

entity data_align is
    Port ( i_resetn         : in STD_LOGIC;
           RefClk           : in STD_LOGIC;
           BITSLIP          : in STD_LOGIC;
           ten_bit_data     : out STD_LOGIC_VECTOR(9 downto 0)
           );
end data_align;

architecture Behavioral of data_align is


 begin

  



end Behavioral;
