library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Alliance Memory AS6C Series
-- Low Power CMOS SRAM, 8 Bits Wide
--
-- The common model of the AS6C chips, which are wrappers that set the number of
-- address bits. Chips that have only one chip enable input leave ce2 open.

entity as6c is
  generic (
    -- Number of address bits. The memory holds 2**ADDRESS_BITS bytes.
    constant ADDRESS_BITS: positive;

    -- Initial memory contents: a test pattern derived from the address if true,
    -- or uninitialized ('U'), like after power-up, if false.
    constant INIT_PATTERN: boolean := false;

    -- Timing requirements (default: -55 speed grade)
    constant t_RC: Time := 55 ns;     -- Read Cycle Time
    constant t_WC: Time := 55 ns;     -- Write Cycle Time
    constant t_AS: Time := 0 ns;      -- Address Set-up Time
    constant t_AW: Time := 50 ns;     -- Address Valid to End of Write
    constant t_CW: Time := 50 ns;     -- Chip Enable to End of Write
    constant t_WP: Time := 45 ns;     -- Write Pulse Width
    constant t_DW: Time := 25 ns;     -- Data to Write Time Overlap
    constant t_WR: Time := 0 ns;      -- Write Recovery Time
    constant t_DH: Time := 0 ns;      -- Data Hold from End of Write Time

    -- Switching characteristics (default: -55 speed grade)
    constant t_AA: Time := 55 ns;     -- Address Access Time
    constant t_ACE: Time := 55 ns;    -- Chip Enable Access Time
    constant t_OE: Time := 30 ns;     -- Output Enable Access Time
    constant t_CLZ: Time := 10 ns;    -- Chip Enable to Output in Low-Z
    constant t_OLZ: Time := 5 ns;     -- Output Enable to Output in Low-Z
    constant t_CHZ: Time := 20 ns;    -- Chip Disable to Output in High-Z
    constant t_OHZ: Time := 20 ns;    -- Output Disable to Output in High-Z
    constant t_OH: Time := 10 ns;     -- Output Hold from Address Change
    constant t_OW: Time := 5 ns;      -- Output Active from End of Write
    constant t_WHZ: Time := 20 ns);   -- Write to Output in High-Z

  port (
    address: in unsigned(ADDRESS_BITS-1 downto 0);
    data: inout std_logic_vector(7 downto 0) := "ZZZZZZZZ";
    we, ce, oe: in std_ulogic;        -- active low
    ce2: in std_ulogic := '1' );      -- active high
end entity;

architecture behavioral of as6c is
  type memory_type is array(0 to 2**ADDRESS_BITS-1) of std_logic_vector(7 downto 0);

  function init return memory_type is
    variable memory : memory_type;
    variable mem_data : integer;
  begin
    if INIT_PATTERN then
      for i in memory'range loop
        mem_data := ((i / 512) mod 16)*16 + (i mod 16);
        memory(i) := std_logic_vector(to_unsigned(mem_data, 8));
      end loop;
    end if;
    return memory;
  end function init;

  procedure check_timing(name: string; actual, required: Time) is
  begin
    assert actual >= required
      report name & " = " & Time'image(actual) & " < " & Time'image(required)
      severity error;
  end procedure;

begin
  main: process ( ce, ce2, we, oe, address, data )
    -- Stands for the distant past, for inputs that have never changed.
    constant long_ago : Time := -1 ms;

    type mode_type is (off, reading, writing);

    variable memory : memory_type := init;
    variable delay : Time;

    -- Current and previous state of the control inputs.
    variable selected, last_selected : boolean := false;
    variable we_low, last_we_low : boolean := false;
    variable mode, last_mode : mode_type := off;
    variable select_time : Time := long_ago;    -- chip became enabled
    variable we_low_time : Time := long_ago;    -- WE became active
    variable write_start : Time := long_ago;
    variable write_end : Time := long_ago;
    variable written : boolean := false;        -- since last address change

    -- Current address and data, along with the values that they had before the
    -- present instant. Since the hold times are zero, address and data may
    -- change at the same instant that a write ends, and it is the values before
    -- the change that count.
    variable last_address, old_address : unsigned(ADDRESS_BITS-1 downto 0);
    variable address_time, old_address_time : Time := long_ago;
    variable last_data, old_data : std_logic_vector(7 downto 0);
    variable data_time, old_data_time : Time := long_ago;

    -- Address and data to be written, and the times they became stable.
    variable write_address : unsigned(ADDRESS_BITS-1 downto 0);
    variable write_address_time : Time;
    variable write_data : std_logic_vector(7 downto 0);
    variable write_data_time : Time;
  begin
    -- Determine the operating mode.
    selected := to_x01(ce) = '0' and to_x01(ce2) = '1';
    we_low := to_x01(we) = '0';

    if selected and we_low then
      mode := writing;
    elsif selected and to_x01(we) = '1' and to_x01(oe) = '0' then
      mode := reading;
    else
      mode := off;
    end if;

    if selected and not last_selected then
      select_time := now;
    end if;

    if we_low and not last_we_low then
      we_low_time := now;
    end if;

    if mode = writing and last_mode /= writing then
      write_start := now;
    end if;

    -- Keep track of address changes, and check the cycle that just ended.
    if address'event then
      if address_time /= now then
        if written then
          check_timing("write cycle time: t_WC", now - address_time, t_WC);
          check_timing("write recovery time: t_WR", now - write_end, t_WR);
        elsif last_mode = reading then
          check_timing("read cycle time: t_RC", now - address_time, t_RC);
        end if;
        written := false;

        old_address := last_address;
        old_address_time := address_time;
      end if;
      address_time := now;
    end if;

    -- Keep track of data changes.
    if data'event then
      if data_time /= now then
        check_timing("data hold from end of write: t_DH", now - write_end, t_DH);

        old_data := last_data;
        old_data_time := data_time;
      end if;
      data_time := now;
    end if;

    -- Write cycle ending? This comes before the outputs are updated so that a
    -- read that begins as the write ends returns the new data.
    if last_mode = writing and mode /= writing then
      if address_time = now then
        write_address := old_address;
        write_address_time := old_address_time;
        check_timing("write cycle time: t_WC", now - write_address_time, t_WC);
        check_timing("write recovery time: t_WR", 0 ns, t_WR);
      else
        write_address := address;
        write_address_time := address_time;
        written := true;
      end if;

      if data_time = now then
        write_data := old_data;
        write_data_time := old_data_time;
        check_timing("data hold from end of write: t_DH", 0 ns, t_DH);
      else
        write_data := data;
        write_data_time := data_time;
      end if;

      -- Check that the address didn't change during the write, and that it was
      -- stable for long enough before and after the write began.
      if write_address_time > write_start then
        report "address changed during write cycle"
          severity error;
      else
        check_timing("address set-up time: t_AS",
          write_start - write_address_time, t_AS);
      end if;
      check_timing("address valid to end of write: t_AW",
        now - write_address_time, t_AW);

      -- Check that the chip has been enabled for long enough.
      check_timing("chip enable to end of write: t_CW", now - select_time, t_CW);

      -- Check that the write pulse was long enough.
      check_timing("write pulse width: t_WP", now - we_low_time, t_WP);

      -- Check that the data has been stable for long enough.
      check_timing("data to write time overlap: t_DW",
        now - write_data_time, t_DW);

      -- Perform write.
      if to_x01(we) /= '1' and to_x01(ce) /= '1' and to_x01(ce2) /= '0' then
        report "control input became unknown during write, nothing written"
          severity error;
      elsif is_x(write_address) then
        report "write to unknown address, nothing written"
          severity error;
      else
        memory(to_integer(write_address)) := to_x01(write_data);
      end if;

      write_end := now;
    end if;

    -- Read mode.
    if mode = reading then
      if last_mode /= reading or address'event then
        -- Output goes to indeterminate low-impedance state at one of
        --   1) t_CLZ after the chip became enabled,
        --   2) t_OLZ after OE became active,
        --   3) t_OW after WE became inactive, or
        --   4) t_OH after the address changed,
        -- whichever is latest.
        delay := maximum(0 ns, t_CLZ - (now - select_time));
        delay := maximum(delay, t_OLZ - oe'last_event);
        delay := maximum(delay, t_OW - we'last_event);
        delay := maximum(delay, t_OH - address'last_event);
        data <= transport "XXXXXXXX" after delay;

        -- Data becomes available at one of
        --   1) t_ACE after the chip became enabled,
        --   2) t_OE after OE became active,
        --   3) t_AA after the address changed, or
        --   4) t_OW after WE became inactive,
        -- whichever is latest.
        delay := maximum(0 ns, t_ACE - (now - select_time));
        delay := maximum(delay, t_OE - oe'last_event);
        delay := maximum(delay, t_AA - address'last_event);
        delay := maximum(delay, t_OW - we'last_event);
        if is_x(address) then
          data <= transport "XXXXXXXX" after delay;
        else
          data <= transport memory(to_integer(address)) after delay;
        end if;
      end if;

    -- Entering write mode.
    elsif mode = writing then
      if last_mode /= writing then
        data <= transport "ZZZZZZZZ" after t_WHZ;
      end if;

    -- Entering standby or output disable mode.
    elsif ce'event or ce2'event or we'event or oe'event then
      if selected then
        data <= transport "ZZZZZZZZ" after t_OHZ;
      else
        data <= transport "ZZZZZZZZ" after t_CHZ;
      end if;
    end if;

    last_selected := selected;
    last_we_low := we_low;
    last_mode := mode;
    last_address := address;
    last_data := data;
  end process;
end architecture;
