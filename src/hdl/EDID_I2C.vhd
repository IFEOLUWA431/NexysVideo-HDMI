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
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
library UNISIM;
use UNISIM.VComponents.all;

entity EDID_I2C is
    Port ( i_resetn : in STD_LOGIC;
           ref_clk    : in STD_LOGIC;
           scl      : inout STD_LOGIC;
           sda      : inout STD_LOGIC;
           hpa      : out STD_LOGIC;
           o_negotiation_done : out STD_LOGIC
           );
end EDID_I2C;

architecture Behavioral of EDID_I2C is
    type state_type is (
        IDLE, START, ACKNOWLEDGE, READ_BYTE, WRITE_EDID, MASTER_ACK, WAIT_FOR_STOP_COND, DONE
    );
    signal state        : state_type := IDLE;
    signal scl_debug  : std_logic;
    signal sda_debug  : std_logic;
    signal scl_delayed  : std_logic;
    
    attribute MARK_DEBUG : string;
    attribute MARK_DEBUG of scl_debug : signal is "TRUE";
    attribute MARK_DEBUG of sda_debug : signal is "TRUE";
    
    signal scl_prev : std_logic := '1';
    signal scl_curr : std_logic := '1';
    signal scl_falling: std_logic := '0';
    signal scl_rising : std_logic := '0';
    signal sda_prev : std_logic := '1';
    signal sda_curr : std_logic := '1';
    signal sda_falling: std_logic := '0';
    signal sda_rising : std_logic := '0';
    signal counter : std_logic := '0';
    signal sequence : std_logic_vector(1 downto 0) := (others => '0');
    
    signal bit_count : integer range 0 to 10 := 0;
    signal received_byte : std_logic_vector(7 downto 0) := (others => '0');
    attribute MARK_DEBUG of received_byte : signal is "TRUE";
    attribute MARK_DEBUG of bit_count : signal is "TRUE";
    
    signal state_debug  : std_logic_vector(3 downto 0):= (others => '1');
    attribute MARK_DEBUG of state_debug : signal is "TRUE";
    attribute MARK_DEBUG of counter : signal is "TRUE";
    attribute MARK_DEBUG of sequence : signal is "TRUE";
    
    signal byte_idx   : integer range 0 to 255 := 0;       -- index within EDID_ROM
    signal edid_data  : std_logic_vector(7 downto 0);      -- current byte being sent
    type edid_array_t is array(0 to 255) of std_logic_vector(7 downto 0);
    
--Identity
--Manufacturer
--HP (Hewlett-Packard)
--Product code
--282C (0x282C)
--Serial number
--01010101
--Monitor name
--HP2159
--Serial string
--3CQ92627BS
--Manufacture date
--Week 26, 2009
--Basic display parameters
--Input type
--Digital (DVI)
--EDID version
--1.3
--Physical size
--480 × 270 mm (21.5")
--Gamma
--2.20
--DPM standby
--Yes
--DPM suspend
--Yes
--DPM active-off
--Yes
--Display type
--RGB colour
--Chromaticity (CIE xy)
--Red
--x=0.640 y=0.330
--Green
--x=0.283 y=0.596
--Blue
--x=0.142 y=0.141
--White (D65)
--x=0.313 y=0.329
--    constant EDID_ROM : edid_array_t := (
--        0  => x"00",  1  => x"FF",  2  => x"FF",  3  => x"FF",  4  => x"FF",  5  => x"FF",  6  => x"FF",  7  => x"00",
--        8  => x"22",  9  => x"F0", 10 => x"2C", 11 => x"28", 12 => x"01", 13 => x"01", 14 => x"01", 15 => x"01",
--        16 => x"1A", 17 => x"13", 18 => x"01", 19 => x"03", 20 => x"80", 21 => x"30", 22 => x"1B", 23 => x"78",
--        24 => x"EE", 25 => x"35", 26 => x"85", 27 => x"A6", 28 => x"56", 29 => x"48", 30 => x"9A", 31 => x"24",
--        32 => x"12", 33 => x"50", 34 => x"54", 35 => x"A1", 36 => x"08", 37 => x"00", 38 => x"81", 39 => x"40",
--        40 => x"81", 41 => x"80", 42 => x"95", 43 => x"00", 44 => x"A9", 45 => x"40", 46 => x"B3", 47 => x"00",
--        48 => x"D1", 49 => x"C0", 50 => x"01", 51 => x"01", 52 => x"01", 53 => x"01", 54 => x"02", 55 => x"3A",
--        56 => x"80", 57 => x"18", 58 => x"71", 59 => x"38", 60 => x"2D", 61 => x"40", 62 => x"58", 63 => x"2C",
--        64 => x"45", 65 => x"00", 66 => x"DD", 67 => x"0C", 68 => x"11", 69 => x"00", 70 => x"00", 71 => x"1E",
--        72 => x"00", 73 => x"00", 74 => x"00", 75 => x"FD", 76 => x"00", 77 => x"30", 78 => x"4C", 79 => x"18",
--        80 => x"5E", 81 => x"11", 82 => x"00", 83 => x"0A", 84 => x"20", 85 => x"20", 86 => x"20", 87 => x"20",
--        88 => x"20", 89 => x"20", 90 => x"00", 91 => x"00", 92 => x"00", 93 => x"FC", 94 => x"00", 95 => x"48",
--        96 => x"50", 97 => x"32", 98 => x"31", 99 => x"35",100 => x"39",101 => x"0A",102 => x"20",103 => x"20",
--       104 => x"20",105 => x"20",106 => x"20",107 => x"20",108 => x"00",109 => x"00",110 => x"00",111 => x"FF",
--       112 => x"00",113 => x"33",114 => x"43",115 => x"51",116 => x"39",117 => x"32",118 => x"36",119 => x"32",
--       120 => x"37",121 => x"42",122 => x"53",123 => x"0A",124 => x"20",125 => x"20",126 => x"01",127 => x"23",
--       128 => x"02",129 => x"03",130 => x"29",131 => x"F1",132 => x"23",133 => x"09",134 => x"07",135 => x"07",
--       136 => x"4F",137 => x"84",138 => x"02",139 => x"03",140 => x"01",141 => x"06",142 => x"07",143 => x"15",
--       144 => x"16",145 => x"11",146 => x"12",147 => x"10",148 => x"1F",149 => x"13",150 => x"14",151 => x"05",
--       152 => x"83",153 => x"01",154 => x"00",155 => x"00",156 => x"6C",157 => x"03",158 => x"0C",159 => x"00",
--       160 => x"10",161 => x"00",162 => x"B8",163 => x"2D",164 => x"C0",165 => x"01",166 => x"01",167 => x"01",
--       168 => x"01",169 => x"8C",170 => x"0A",171 => x"D0",172 => x"8A",173 => x"20",174 => x"E0",175 => x"2D",
--       176 => x"10",177 => x"10",178 => x"3E",179 => x"96",180 => x"00",181 => x"DD",182 => x"0C",183 => x"11",
--       184 => x"00",185 => x"00",186 => x"18",187 => x"8C",188 => x"0A",189 => x"D0",190 => x"90",191 => x"20",
--       192 => x"40",193 => x"31",194 => x"20",195 => x"0C",196 => x"40",197 => x"55",198 => x"00",199 => x"DD",
--       200 => x"0C",201 => x"11",202 => x"00",203 => x"00",204 => x"18",205 => x"01",206 => x"1D",207 => x"80",
--       208 => x"18",209 => x"71",210 => x"1C",211 => x"16",212 => x"20",213 => x"58",214 => x"2C",215 => x"25",
--       216 => x"00",217 => x"DD",218 => x"0C",219 => x"11",220 => x"00",221 => x"00",222 => x"9E",223 => x"01",
--       224 => x"1D",225 => x"80",226 => x"D0",227 => x"72",228 => x"1C",229 => x"16",230 => x"20",231 => x"10",
--       232 => x"2C",233 => x"25",234 => x"80",235 => x"DD",236 => x"0C",237 => x"11",238 => x"00",239 => x"00",
--       240 => x"9E",241 => x"00",242 => x"00",243 => x"00",244 => x"00",245 => x"00",246 => x"00",247 => x"00",
--       248 => x"00",249 => x"00",250 => x"00",251 => x"00",252 => x"00",253 => x"00",254 => x"00",255 => x"7E"
--    ); 
    
constant EDID_ROM : edid_array_t := (
          0 => x"00",  1 => x"FF",  2 => x"FF",  3 => x"FF",  4 => x"FF",  5 => x"FF",  6 => x"FF",  7 => x"00",
          8 => x"1E",  9 => x"73", 10 => x"01", 11 => x"00", 12 => x"01", 13 => x"00", 14 => x"00", 15 => x"00",
         16 => x"01", 17 => x"24", 18 => x"01", 19 => x"03", 20 => x"80", 21 => x"00", 22 => x"00", 23 => x"78",
         24 => x"07", 25 => x"EE", 26 => x"91", 27 => x"A3", 28 => x"54", 29 => x"4C", 30 => x"99", 31 => x"26",
         32 => x"0F", 33 => x"50", 34 => x"54", 35 => x"00", 36 => x"00", 37 => x"00", 38 => x"01", 39 => x"01",
         40 => x"01", 41 => x"01", 42 => x"01", 43 => x"01", 44 => x"01", 45 => x"01", 46 => x"01", 47 => x"01",
         48 => x"01", 49 => x"01", 50 => x"01", 51 => x"01", 52 => x"01", 53 => x"01", 54 => x"60", 55 => x"09",
         56 => x"80", 57 => x"A0", 58 => x"20", 59 => x"E0", 60 => x"14", 61 => x"10", 62 => x"18", 63 => x"38",
         64 => x"34", 65 => x"00", 66 => x"00", 67 => x"00", 68 => x"00", 69 => x"00", 70 => x"00", 71 => x"18",
         72 => x"00", 73 => x"00", 74 => x"00", 75 => x"FD", 76 => x"00", 77 => x"3C", 78 => x"3C", 79 => x"1E",
         80 => x"20", 81 => x"03", 82 => x"00", 83 => x"0A", 84 => x"20", 85 => x"20", 86 => x"20", 87 => x"20",
         88 => x"20", 89 => x"20", 90 => x"00", 91 => x"00", 92 => x"00", 93 => x"FC", 94 => x"00", 95 => x"65",
         96 => x"64", 97 => x"69", 98 => x"64", 99 => x"2E", 100 => x"62", 101 => x"75", 102 => x"69", 103 => x"6C",
        104 => x"64", 105 => x"0A", 106 => x"20", 107 => x"20", 108 => x"00", 109 => x"00", 110 => x"00", 111 => x"10",
        112 => x"00", 113 => x"00", 114 => x"00", 115 => x"00", 116 => x"00", 117 => x"00", 118 => x"00", 119 => x"00",
        120 => x"00", 121 => x"00", 122 => x"00", 123 => x"00", 124 => x"00", 125 => x"00", 126 => x"01", 127 => x"13",
        128 => x"02", 129 => x"03", 130 => x"11", 131 => x"B1", 132 => x"41", 133 => x"01", 134 => x"E2", 135 => x"00",
        136 => x"CA", 137 => x"67", 138 => x"03", 139 => x"0C", 140 => x"00", 141 => x"00", 142 => x"00", 143 => x"00",
        144 => x"06", 145 => x"60", 146 => x"09", 147 => x"80", 148 => x"A0", 149 => x"20", 150 => x"E0", 151 => x"14",
        152 => x"10", 153 => x"18", 154 => x"38", 155 => x"34", 156 => x"00", 157 => x"00", 158 => x"00", 159 => x"00",
        160 => x"00", 161 => x"00", 162 => x"18", 163 => x"00", 164 => x"00", 165 => x"00", 166 => x"00", 167 => x"00",
        168 => x"00", 169 => x"00", 170 => x"00", 171 => x"00", 172 => x"00", 173 => x"00", 174 => x"00", 175 => x"00",
        176 => x"00", 177 => x"00", 178 => x"00", 179 => x"00", 180 => x"00", 181 => x"00", 182 => x"00", 183 => x"00",
        184 => x"00", 185 => x"00", 186 => x"00", 187 => x"00", 188 => x"00", 189 => x"00", 190 => x"00", 191 => x"00",
        192 => x"00", 193 => x"00", 194 => x"00", 195 => x"00", 196 => x"00", 197 => x"00", 198 => x"00", 199 => x"00",
        200 => x"00", 201 => x"00", 202 => x"00", 203 => x"00", 204 => x"00", 205 => x"00", 206 => x"00", 207 => x"00",
        208 => x"00", 209 => x"00", 210 => x"00", 211 => x"00", 212 => x"00", 213 => x"00", 214 => x"00", 215 => x"00",
        216 => x"00", 217 => x"00", 218 => x"00", 219 => x"00", 220 => x"00", 221 => x"00", 222 => x"00", 223 => x"00",
        224 => x"00", 225 => x"00", 226 => x"00", 227 => x"00", 228 => x"00", 229 => x"00", 230 => x"00", 231 => x"00",
        232 => x"00", 233 => x"00", 234 => x"00", 235 => x"00", 236 => x"00", 237 => x"00", 238 => x"00", 239 => x"00",
        240 => x"00", 241 => x"00", 242 => x"00", 243 => x"00", 244 => x"00", 245 => x"00", 246 => x"00", 247 => x"00",
        248 => x"00", 249 => x"00", 250 => x"00", 251 => x"00", 252 => x"00", 253 => x"00", 254 => x"00", 255 => x"86"
    );    
    
    
    signal DEBUG   : integer range 0 to 250 := 0;       -- index within EDID_ROM
    attribute MARK_DEBUG of byte_idx : signal is "TRUE";
    attribute MARK_DEBUG of edid_data : signal is "TRUE";
    attribute MARK_DEBUG of DEBUG : signal is "TRUE";

    -- IDELAYCTRL: IDELAYE2/ODELAYE2 Tap Delay Value Control
    --             7 Series
    -- Xilinx HDL Language Template, version 2025.1
 begin 
 
 
 
    process(ref_clk)
    begin
        if rising_edge(ref_clk) then
            if state = IDLE then
                state_debug <= "0000";
            elsif state = START then
                state_debug <= "0001";
            elsif state = READ_BYTE then
                state_debug <= "0010";
            elsif state = ACKNOWLEDGE then
                state_debug <= "0011";
            elsif state = WRITE_EDID then
                state_debug <= "0100";  
            elsif state = MASTER_ACK then
                state_debug <= "0101";  
            elsif state = WAIT_FOR_STOP_COND then
                state_debug <= "0110";   
            end if;
        end if;
    end process;

    process(ref_clk)
    begin
        if rising_edge(ref_clk) then
            scl_prev <= scl_curr;          -- store previous value
            scl_curr <= scl;               -- sample current SCL directly
    
            -- Rising edge: previous 0, current 1
            if (scl_prev = '0' and scl_curr = '1') then
                scl_rising <= '1';
            else
                scl_rising <= '0';
            end if;
    
            -- Falling edge: previous 1, current 0
            if (scl_prev = '1' and scl_curr = '0') then
                scl_falling <= '1';
            else
                scl_falling <= '0';
            end if;
        end if;
    end process;
    
    process(ref_clk)
    begin
        if rising_edge(ref_clk) then
            sda_prev <= sda_curr;          -- store previous value
            sda_curr <= sda;               -- sample current SCL directly
    
            -- Rising edge: previous 0, current 1
            if (sda_prev = '0' and sda_curr = '1') then
                sda_rising <= '1';
            else
                sda_rising <= '0';
            end if;
    
            -- Falling edge: previous 1, current 0
            if (sda_prev = '1' and sda_curr = '0') then
                sda_falling <= '1';
            else
                sda_falling <= '0';
            end if;
        end if;
    end process;
    
    process(ref_clk)
    begin
        if rising_edge(ref_clk) then
            if i_resetn = '0' then
                o_negotiation_done <= '0';
            else
                if byte_idx = 255 then
                    o_negotiation_done <= '1';
                else
                    o_negotiation_done <= '0';
                end if;
            end if;
        end if;     
    end process;


    process(ref_clk)
        variable received_int : integer;
    begin
        if rising_edge(ref_clk) then
            if i_resetn = '0' then
                hpa <= '0';
                scl <= 'Z';
                sda <= 'Z';
                received_byte <= (others => '0');
                bit_count <= 0;
                state <= idle;
                counter <= '0';
                sequence <= (others => '0');
                byte_idx <= 0;
                DEBUG <=0;
                
            else
                hpa <= '1';
                case state is
                    when IDLE =>
                        hpa <= '1';
                        scl <= 'Z';
                        sda <= 'Z';
                        
                        if scl = '1' and sda_falling = '1' then
                            state <= START;
                            DEBUG <= DEBUG +1;
                        end if; 
                       
                    when START =>
                        hpa <= '1';
                        scl <= 'Z';
                        sda <= 'Z';
                        
                        if scl_falling = '1' then
                            state <= READ_BYTE;
                        end if;
                    
                    when READ_BYTE =>
                        if scl_rising = '1' then
                            received_byte <= received_byte(6 downto 0) & sda;
                            
                            if bit_count = 7 then
                                bit_count <= 0;
                                state <= ACKNOWLEDGE;  -- After 8 bits, move to ACK or next state
                            else
                                bit_count <= bit_count + 1;
                            end if;  
                        end if; 
                    
                    when ACKNOWLEDGE =>
                        if scl_falling = '1' and counter = '0' and sequence = "00" then
                            if received_byte = x"A0" then
                                sda <= '0';
                                counter <= '1';
                            else
                                sda <= 'Z';
                                state <= WAIT_FOR_STOP_COND;
                                counter <= '0';
                            end if;
                        elsif scl_falling = '1' and counter = '1' and sequence = "00" then
                            sda <= 'Z';
                            state <= READ_BYTE;
                            sequence <= "01";
                            counter <= '0'; 
                        elsif scl_falling = '1' and counter = '0' and sequence = "01" then
                            received_int := to_integer(unsigned(received_byte));
                            byte_idx <= received_int;
                            
                            if (received_int >= 0) and (received_int <= 255) then
                                sda <= '0';
                                counter <= '1';
                            else
                                sda <= 'Z';
                                state <= WAIT_FOR_STOP_COND;
                                counter <= '0';
                                sequence <= "00";
                            end if;
                        elsif scl_falling = '1' and counter = '1' and sequence = "01" then
                            sda <= 'Z';
                            state <= IDLE;
                            sequence <= "10";
                            counter <= '0'; 
                        elsif scl_falling = '1' and counter = '0' and sequence = "10" then
                            if received_byte = x"A1" then
                                sda <= '0';
                                counter <= '1';
                            else
                                sda <= 'Z';
                                state <= WAIT_FOR_STOP_COND;
                                counter <= '0';
                                sequence <= "00";
                            end if;
                        elsif scl_rising = '1' and counter = '1' and sequence = "10" then
                            edid_data <= EDID_ROM(byte_idx);
                            counter <= '1';
                        elsif scl_falling = '1' and counter = '1' and sequence = "10" then
                            sda <= edid_data(7);
                            --sda <= 'Z';
                            bit_count <= bit_count + 1;
                            state <= WRITE_EDID;
                            sequence <= "11";
                            counter <= '0'; 
                        end if;
                        
                    when WRITE_EDID =>
                        if scl_falling = '1' then
                            if bit_count < 8 then
                                -- Set SDA to current bit (MSB first)
                                sda <= edid_data(7 - bit_count);
                                --sda <= 'Z';
                                bit_count <= bit_count + 1;
                        
                            elsif bit_count = 8 then
                                -- Release SDA for master's ACK
                                sda <= 'Z';
                                bit_count <= 0;
                                state <= MASTER_ACK;
                            end if;
                        end if;
                        
                    when MASTER_ACK =>
                            
                        if scl_rising = '1' then
                         -- Prepare next byte if master ACKs (optional: check ACK here)
                            if sda = '0' then
                                if byte_idx < 255 then
                                    byte_idx <= byte_idx + 1;
                                    edid_data <= EDID_ROM(byte_idx + 1);
                                else
                                   state <= WAIT_FOR_STOP_COND;
                                end if;
                            else
                                -- Master NACKed: end transmission
                                state <= WAIT_FOR_STOP_COND;
                                sequence <= (others => '0');
                            end if;
                            
                         elsif scl_falling = '1' then 
                            -- Prepare to send next byte if continuing
                            sda <= edid_data(7);
                            --sda <= 'Z';
                            bit_count <= bit_count + 1;
                            state <= WRITE_EDID;
                        end if;
                            
                    when WAIT_FOR_STOP_COND =>
                        sda <= 'Z';
                        byte_idx <= 0;
                        if scl = '1' and sda_rising = '1' then
                            state <= IDLE;
                        end if;
                                        
                    when others =>
                        state <= IDLE;
                end case;
            end if;
        end if;
    end process;
    
    
    scl_debug <= scl;
    sda_debug <= sda;

end Behavioral;


