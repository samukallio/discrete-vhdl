library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Microchip (Atmel) AT28C256-15
-- 32K x 8 Bit Parallel EEPROM
--
-- Only reading is modeled. Attempting to write to the chip reports an error, and
-- leaves the contents unchanged.
--
-- The timing is that of the common model in at28c.vhdl.

entity at28c256 is
  generic (
    -- Path of a raw binary file with the contents of the memory. Simulators
    -- generally resolve a relative path against the directory that the
    -- simulation is run from.
    --
    -- Addresses past the end of the file are erased (FF), as is the entire
    -- memory if the path is empty. Only the first 32768 bytes of a longer file
    -- are used, and a note is reported if any of the others are non-zero.
    constant BIN_FILE: string := "");

  port (
    address: in unsigned(14 downto 0);
    data: out std_logic_vector(7 downto 0) := "ZZZZZZZZ";
    ce, oe: in std_ulogic;            -- active low
    we: in std_ulogic := '1' );       -- active low
end entity;

architecture behavioral of at28c256 is
begin
  chip: entity work.at28c(behavioral)
    generic map (
      ADDRESS_BITS => 15,
      BIN_FILE => BIN_FILE)
    port map (
      address => address,
      data => data,
      ce => ce,
      oe => oe,
      we => we);
end architecture;
