library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Microchip (Atmel) AT28C Series
-- Parallel EEPROM, 8 Bits Wide
--
-- The common model of the AT28C chips, which are wrappers that set the number of
-- address bits.
--
-- Only reading is modeled. Attempting to write to the chip reports an error, and
-- leaves the contents unchanged.

entity at28c is
  generic (
    -- Number of address bits. The memory holds 2**ADDRESS_BITS bytes.
    constant ADDRESS_BITS: positive;

    -- Path of a raw binary file with the contents of the memory. Simulators
    -- generally resolve a relative path against the directory that the
    -- simulation is run from.
    --
    -- Addresses past the end of the file are erased (FF), as is the entire
    -- memory if the path is empty. If the file is longer than the memory, the
    -- rest is ignored, and a note is reported if any of it is non-zero.
    constant BIN_FILE: string := "";

    -- Switching characteristics (default: -15 speed grade)
    constant t_ACC: Time := 150 ns;   -- Address to Output Delay
    constant t_CE: Time := 150 ns;    -- CE to Output Delay
    constant t_OE: Time := 70 ns;     -- OE to Output Delay
    constant t_DF: Time := 50 ns;     -- CE or OE to Output Float
    constant t_OH: Time := 0 ns);     -- Output Hold from Address Change

  port (
    address: in unsigned(ADDRESS_BITS-1 downto 0);
    data: out std_logic_vector(7 downto 0) := "ZZZZZZZZ";
    ce, oe: in std_ulogic;            -- active low
    we: in std_ulogic := '1' );       -- active low
end entity;

architecture behavioral of at28c is
  type memory_type is array(0 to 2**ADDRESS_BITS-1) of std_logic_vector(7 downto 0);

  impure function load(path: string) return memory_type is
    type binary_file is file of character;
    file bin : binary_file;
    variable status : file_open_status;
    variable byte : character;
    variable offset : natural := 0;
    variable ignored_data : boolean := false;
    variable memory : memory_type := (others => "11111111");
  begin
    if path'length = 0 then
      return memory;
    end if;

    file_open(status, bin, path, read_mode);
    if status /= open_ok then
      report "cannot open binary file """ & path & """"
        severity failure;
      return memory;
    end if;

    while not endfile(bin) loop
      read(bin, byte);
      if offset <= memory'high then
        memory(offset) :=
          std_logic_vector(to_unsigned(character'pos(byte), 8));
      elsif byte /= NUL then
        ignored_data := true;
      end if;
      offset := offset + 1;
    end loop;
    file_close(bin);

    if ignored_data then
      report "binary file """ & path & """ is " & integer'image(offset) &
        " bytes long, ignoring non-zero data past the first " &
        integer'image(memory'length) & " bytes"
        severity note;
    end if;

    return memory;
  end function load;

  constant memory : memory_type := load(BIN_FILE);

begin
  read_cycle: process ( ce, oe, address )
    variable reading, last_reading : boolean := false;
    variable delay : Time;
  begin
    reading := to_x01(ce) = '0' and to_x01(oe) = '0';

    if reading then
      if address'event or not last_reading then
        -- Output becomes indeterminate t_OH after the address changed, or as
        -- soon as it is enabled, since no minimum delay is specified.
        if last_reading then
          data <= transport "XXXXXXXX" after t_OH;
        else
          data <= transport "XXXXXXXX";
        end if;

        -- Data becomes available at one of
        --   1) t_ACC after the address changed,
        --   2) t_CE after CE became active, or
        --   3) t_OE after OE became active,
        -- whichever is latest.
        delay := maximum(0 ns, t_ACC - address'last_event);
        delay := maximum(delay, t_CE - ce'last_event);
        delay := maximum(delay, t_OE - oe'last_event);
        if not is_x(address) then
          data <= transport memory(to_integer(address)) after delay;
        end if;
      end if;

    -- Output floats after CE or OE became inactive, whichever was first.
    elsif last_reading then
      data <= transport "ZZZZZZZZ" after t_DF;
    end if;

    last_reading := reading;
  end process;

  -- A write begins when both CE and WE are active. It is inhibited by OE.
  write_cycle: process ( ce, oe, we )
  begin
    assert not (to_x01(ce) = '0' and to_x01(we) = '0' and to_x01(oe) = '1')
      report "write attempted, but writing is not modeled"
      severity error;
  end process;
end architecture;
