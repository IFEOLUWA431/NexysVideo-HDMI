----------------------------------------------------------------------------------
-- Module: reset_sync
-- Description:
--   Generic single-stage reset synchroniser block. Takes an asynchronous
--   active-low reset (which may come from a different clock domain) and
--   produces a clean active-low reset that:
--
--     * ASSERTS asynchronously   - works even when target_clk is stopped
--     * DEASSERTS synchronously  - clean release on target_clk, no metastability
--
--   This is the "async assert, sync deassert" reset pattern - the canonical
--   FPGA reset synchroniser.
--
-- Usage: instantiate one per clock domain. The async_resetn input can come
--        from any source (raw button, another domain's reset, MMCM LOCKED
--        gated, etc).
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity reset_sync is
    Port (
        target_clk      : in  STD_LOGIC;  -- the clock to synchronise into
        async_resetn    : in  STD_LOGIC;  -- async source, active-low
        sync_resetn     : out STD_LOGIC   -- async assert, sync deassert
    );
end reset_sync;

architecture Behavioral of reset_sync is
    signal meta1 : std_logic := '0';
    signal meta2 : std_logic := '0';

    -- Tell Vivado these are an async-reset synchroniser; place them
    -- physically adjacent and don't optimise them away.
    attribute ASYNC_REG          : string;
    attribute ASYNC_REG of meta1 : signal is "TRUE";
    attribute ASYNC_REG of meta2 : signal is "TRUE";
begin

    process(target_clk, async_resetn)
    begin
        if async_resetn = '0' then        -- async assert
            meta1 <= '0';
            meta2 <= '0';
        elsif rising_edge(target_clk) then -- sync deassert (2 cycles)
            meta1 <= '1';
            meta2 <= meta1;
        end if;
    end process;

    sync_resetn <= meta2;

end Behavioral;