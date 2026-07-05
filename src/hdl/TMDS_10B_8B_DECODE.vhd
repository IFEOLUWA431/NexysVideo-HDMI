----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use work.DVI_Constants.ALL;

entity tmds_10b_8b_decode is
    Port (
            i_resetn        : in  STD_LOGIC;
            PixelClk        : in  STD_LOGIC;
            ten_bit_data    : in  STD_LOGIC_VECTOR(9 downto 0);
            eight_bit_data  : out  STD_LOGIC_VECTOR(7 downto 0);
            phase_locked    : in STD_LOGIC;
            active_data     : in STD_LOGIC;
            ctrl_word       : out STD_LOGIC_VECTOR(1 downto 0)
    );
end tmds_10b_8b_decode;

architecture Behavioral of tmds_10b_8b_decode is

begin
    process(PixelClk)
    begin
        if rising_edge(PixelClk) then
        

            if i_resetn = '0' or phase_locked = '0' then
                eight_bit_data <= (others => '0');
                ctrl_word      <= (others => '0');
            
            else
                if active_data  = '0' then
                    if ten_bit_data = kCtlTkn0 then
                        ctrl_word <= "00";
                    elsif ten_bit_data = kCtlTkn1 then
                        ctrl_word <= "01";
                    elsif ten_bit_data = kCtlTkn2 then 
                        ctrl_word <= "10";
                    elsif ten_bit_data = kCtlTkn3 then
                        ctrl_word <= "11";
                    end if;
                else
                    if ten_bit_data(9) = '1' then
                        if ten_bit_data(8) = '1' then
                            eight_bit_data(0) <= not ten_bit_data(0);
                            eight_bit_data(1) <= not (ten_bit_data(1)) xor not (ten_bit_data(0));
                            eight_bit_data(2) <= not (ten_bit_data(2)) xor not (ten_bit_data(1));
                            eight_bit_data(3) <= not (ten_bit_data(3)) xor not (ten_bit_data(2));
                            eight_bit_data(4) <= not (ten_bit_data(4)) xor not (ten_bit_data(3));
                            eight_bit_data(5) <= not (ten_bit_data(5)) xor not (ten_bit_data(4));
                            eight_bit_data(6) <= not (ten_bit_data(6)) xor not (ten_bit_data(5));
                            eight_bit_data(7) <= not (ten_bit_data(7)) xor not (ten_bit_data(6));
                        else
                            eight_bit_data(0) <= not ten_bit_data(0);
                            eight_bit_data(1) <= not (ten_bit_data(1)) xnor not (ten_bit_data(0));
                            eight_bit_data(2) <= not (ten_bit_data(2)) xnor not (ten_bit_data(1));
                            eight_bit_data(3) <= not (ten_bit_data(3)) xnor not (ten_bit_data(2));
                            eight_bit_data(4) <= not (ten_bit_data(4)) xnor not (ten_bit_data(3));
                            eight_bit_data(5) <= not (ten_bit_data(5)) xnor not (ten_bit_data(4));
                            eight_bit_data(6) <= not (ten_bit_data(6)) xnor not (ten_bit_data(5));
                            eight_bit_data(7) <= not (ten_bit_data(7)) xnor not (ten_bit_data(6));
                        
                        end if;
                    else
                        if ten_bit_data(8) = '1' then
                            eight_bit_data(0) <= ten_bit_data(0);
                            eight_bit_data(1) <= ten_bit_data(1) xor ten_bit_data(0);
                            eight_bit_data(2) <= ten_bit_data(2) xor ten_bit_data(1);
                            eight_bit_data(3) <= ten_bit_data(3) xor ten_bit_data(2);
                            eight_bit_data(4) <= ten_bit_data(4) xor ten_bit_data(3);
                            eight_bit_data(5) <= ten_bit_data(5) xor ten_bit_data(4);
                            eight_bit_data(6) <= ten_bit_data(6) xor  ten_bit_data(5);
                            eight_bit_data(7) <= ten_bit_data(7) xor ten_bit_data(6);
                        else
                            eight_bit_data(0) <= ten_bit_data(0);
                            eight_bit_data(1) <= ten_bit_data(1) xor ten_bit_data(0);
                            eight_bit_data(2) <= ten_bit_data(2) xor ten_bit_data(1);
                            eight_bit_data(3) <= ten_bit_data(3) xor ten_bit_data(2);
                            eight_bit_data(4) <= ten_bit_data(4) xor ten_bit_data(3);
                            eight_bit_data(5) <= ten_bit_data(5) xor ten_bit_data(4);
                            eight_bit_data(6) <= ten_bit_data(6) xor ten_bit_data(5);
                            eight_bit_data(7) <= ten_bit_data(7) xor ten_bit_data(6);        
                        end if;
                    end if;
                end if;
            end if;
        end if; 
    end process;                        
end Behavioral;

