library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tmds_channel_bonding is
    Port ( i_resetn         : in  STD_LOGIC;
           PixelClk         : in  STD_LOGIC;
           vid_bData        : in  STD_LOGIC_VECTOR(7 downto 0);
           vid_gData        : in  STD_LOGIC_VECTOR(7 downto 0);
           vid_rData        : in  STD_LOGIC_VECTOR(7 downto 0);
           vid_pData        : out STD_LOGIC_VECTOR(23 downto 0);
           b_phase_locked   : in  STD_LOGIC;
           g_phase_locked   : in  STD_LOGIC;
           r_phase_locked   : in  STD_LOGIC
    );
end tmds_channel_bonding;

architecture Behavioral of tmds_channel_bonding is

    -- When each channel first locked (in counter cycles since reset)
    signal cnt           : unsigned(7 downto 0) := (others => '0');
    signal b_first       : unsigned(7 downto 0) := (others => '0');
    signal g_first       : unsigned(7 downto 0) := (others => '0');
    signal r_first       : unsigned(7 downto 0) := (others => '0');
    signal b_seen        : std_logic := '0';
    signal g_seen        : std_logic := '0';
    signal r_seen        : std_logic := '0';
    signal all_seen      : std_logic;
    signal w_vid_pData   : STD_LOGIC_VECTOR(23 downto 0);
    

    -- Computed delay per channel (use as tap index into shift register)
    signal b_delay       : integer range 0 to 12 := 0;
    signal g_delay       : integer range 0 to 12 := 0;
    signal r_delay       : integer range 0 to 12 := 0;

    -- Shift registers (13 deep, indices 0..12)
    type sr_t is array (0 to 12) of std_logic_vector(7 downto 0);
    signal b_sr : sr_t := (others => (others => '0'));
    signal g_sr : sr_t := (others => (others => '0'));
    signal r_sr : sr_t := (others => (others => '0'));

    attribute MARK_DEBUG : string;
    attribute MARK_DEBUG of b_first : signal is "TRUE";
    attribute MARK_DEBUG of g_first : signal is "TRUE";
    attribute MARK_DEBUG of r_first : signal is "TRUE";
    attribute MARK_DEBUG of b_delay : signal is "TRUE";
    attribute MARK_DEBUG of g_delay : signal is "TRUE";
    attribute MARK_DEBUG of r_delay : signal is "TRUE";

begin

--        ila_pixelclk1_wrapper : entity work.ila_pixelclk1_wrapper
--        port map (
--            PixelClk    => PixelClk,
--            probe0      => w_vid_pData,
--            probe1(0)   => b_phase_locked,
--            probe2(0)   => g_phase_locked,
--            probe3(0)   => r_phase_locked,
--            probe4(0)   => all_seen,
--            probe5      => vid_bData,
--            probe6      => vid_gData,
--            probe7      => vid_rData
--            );
  all_seen <= b_seen and g_seen and r_seen;
    vid_pData <= w_vid_pData;
    -- =========================================================================
    -- Measurement: record cycle count when each channel first locks
    -- =========================================================================
    process(PixelClk)
    begin
        if rising_edge(PixelClk) then
            if i_resetn = '0' then
                cnt     <= (others => '0');
                b_seen  <= '0';
                g_seen  <= '0';
                r_seen  <= '0';
                b_first <= (others => '0');
                g_first <= (others => '0');
                r_first <= (others => '0');
                b_delay <= 0;
                g_delay <= 0;
                r_delay <= 0;
            else
                if all_seen = '0' then
                    cnt <= cnt + 1;
                end if;

                if b_seen = '0' and b_phase_locked = '1' then
                    b_first <= cnt;
                    b_seen  <= '1';
                end if;
                if g_seen = '0' and g_phase_locked = '1' then
                    g_first <= cnt;
                    g_seen  <= '1';
                end if;
                if r_seen = '0' and r_phase_locked = '1' then
                    r_first <= cnt;
                    r_seen  <= '1';
                end if;

                -- Once all three captured, compute delays
                -- Slowest channel = 0 delay, others delayed by (this - slowest)
                if all_seen = '1' then
                    if b_first <= g_first and b_first <= r_first then
                        -- Blue is slowest
                        b_delay <= 0;
                        g_delay <= to_integer(g_first - b_first);
                        r_delay <= to_integer(r_first - b_first);
                    elsif g_first <= r_first then
                        -- Green is slowest
                        b_delay <= to_integer(b_first - g_first);
                        g_delay <= 0;
                        r_delay <= to_integer(r_first - g_first);
                    else
                        -- Red is slowest
                        b_delay <= to_integer(b_first - r_first);
                        g_delay <= to_integer(g_first - r_first);
                        r_delay <= 0;
                    end if;
                end if;
            end if;
        end if;
    end process;

    -- =========================================================================
    -- Shift registers: each channel feeds its data in at index 0,
    -- the older values shift down
    -- =========================================================================
    process(PixelClk)
    begin
        if rising_edge(PixelClk) then
            if i_resetn = '0' then
                b_sr <= (others => (others => '0'));
                g_sr <= (others => (others => '0'));
                r_sr <= (others => (others => '0'));
            else
                b_sr(0) <= vid_bData;
                g_sr(0) <= vid_gData;
                r_sr(0) <= vid_rData;
                for i in 1 to 12 loop
                    b_sr(i) <= b_sr(i-1);
                    g_sr(i) <= g_sr(i-1);
                    r_sr(i) <= r_sr(i-1);
                end loop;
            end if;
        end if;
    end process;

    -- =========================================================================
    -- Tap each shift register at the computed delay
    -- The FASTEST channel needs the MOST delay (taken from a later tap).
    -- =========================================================================
    w_vid_pData(7 downto 0)   <= b_sr(b_delay);
    w_vid_pData(15 downto 8)  <= g_sr(g_delay);
    w_vid_pData(23 downto 16) <= r_sr(r_delay);

end Behavioral;