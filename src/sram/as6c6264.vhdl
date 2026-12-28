library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Alliance Memory AS6C6264-55
-- 8K x 8 Bit Low Power CMOS SRAM
--
-- The timing is that of the common model in as6c.vhdl.

entity as6c6264 is
  generic (
    -- Initial memory contents: a test pattern derived from the address if true,
    -- or uninitialized ('U'), like after power-up, if false.
    constant INIT_PATTERN: boolean := false);

  port (
    address: in unsigned(12 downto 0);
    data: inout std_logic_vector(7 downto 0) := "ZZZZZZZZ";
    we, ce, oe: in std_ulogic;        -- active low
    ce2: in std_ulogic := '1' );      -- active high
end entity;

architecture behavioral of as6c6264 is
begin
  chip: entity work.as6c(behavioral)
    generic map (
      ADDRESS_BITS => 13,
      INIT_PATTERN => INIT_PATTERN)
    port map (
      address => address,
      data => data,
      we => we,
      ce => ce,
      oe => oe,
      ce2 => ce2);
end architecture;
