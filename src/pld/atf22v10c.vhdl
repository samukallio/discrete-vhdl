library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use std.textio.all;

-- Microchip (Atmel) ATF22V10C-15
-- High-Performance Electrically Erasable Programmable Logic Device
--
-- The logic is loaded from a JEDEC file (.jed) during elaboration. The optional
-- pin-controlled power-down mode is not supported.

entity atf22v10c is
  generic (
    -- Path of the JEDEC file. Simulators generally resolve a relative path
    -- against the directory that the simulation is run from.
    constant JED_FILE: string;

    -- Timing requirements (default: -15 speed grade)
    -- The hold time of all inputs is zero.
    constant t_W: Time := 6 ns;       -- Clock width (CLK H/L)
    constant t_S: Time := 10 ns;      -- Input or feedback setup before CLK
    constant t_AW: Time := 15 ns;     -- Asynchronous reset width
    constant t_AR: Time := 10 ns;     -- Asynchronous reset recovery before CLK
    constant t_SP: Time := 10 ns;     -- Synchronous preset setup before CLK
    constant t_SPR: Time := 10 ns;    -- Synchronous preset recovery before CLK

    -- Switching characteristics (default: -15 speed grade)
    constant t_PD: Time := 15 ns;     -- Input or feedback to combinatorial output
    constant t_CO: Time := 8 ns;      -- CLK to registered output
    constant t_CF: Time := 2.5 ns;    -- CLK to register feedback
    constant t_EA: Time := 15 ns;     -- Input to output enable
    constant t_ER: Time := 15 ns;     -- Input to output disable
    constant t_AP: Time := 20 ns);    -- Input to asynchronous reset of register

  port (
    -- Vector elements are numbered by DIP pin. Inputs may be left open if the
    -- logic doesn't depend on them.
    CLK : in std_ulogic := 'U';       -- pin 1, also a logic input
    I : in std_ulogic_vector(11 downto 2) := (others => 'U');
    I13 : in std_ulogic := 'U';
    IO : inout std_logic_vector(23 downto 14) := (others => 'Z'));
end entity atf22v10c;

architecture behavioral of atf22v10c is
  ------------------------------------------------------------------------------
  -- Fuse map
  --
  -- Fuses 0 to 5807 are the AND array, with one row of 44 fuses per product
  -- term. A fuse value of 0 connects an array input to the product term. The
  -- columns alternate between the true and the complement of each input.
  --
  -- The first row is the asynchronous reset term, and the last row is the
  -- synchronous preset term. In between are the rows of each macrocell, from
  -- pin 23 to pin 14: an output enable term, followed by the logic terms.
  --
  -- Fuses 5808 to 5827 are the S0 and S1 configuration bits of each macrocell.
  -- They may be followed by a 64-bit user signature, which has no function.

  constant ROW_COUNT : natural := 132;
  constant INPUT_COUNT : natural := 22;
  constant CELL_COUNT : natural := 10;
  constant CONFIG_FUSES : natural := ROW_COUNT * INPUT_COUNT * 2;
  constant LOGIC_FUSES : natural := CONFIG_FUSES + CELL_COUNT * 2;
  constant SIGNATURE_FUSES : natural := 64;

  subtype fuse_map is std_ulogic_vector(0 to LOGIC_FUSES + SIGNATURE_FUSES - 1);

  -- Macrocell 0 is pin 23, macrocell 9 is pin 14.
  type term_count_array is array(0 to CELL_COUNT-1) of natural;
  constant TERM_COUNTS : term_count_array := (8, 10, 12, 14, 16, 16, 14, 12, 10, 8);

  constant AR_ROW : natural := 0;
  constant SP_ROW : natural := ROW_COUNT - 1;

  -- Load the fuse map from a JEDEC file.
  impure function load_fuses(path: string) return fuse_map is
    file jed : text;
    variable status : file_open_status;
    variable buf : line;

    type state_type is (
      header, field_start, skip_field, q_field, fuse_count_field,
      default_field, address_field, data_field, checksum_field, done);
    variable state : state_type := header;

    variable fuses : fuse_map := (others => 'U');
    variable default_fuse : std_ulogic := 'U';
    variable fuse_count : natural := 0;
    variable address : natural := 0;
    variable has_digits : boolean := false;
    variable has_checksum : boolean := false;
    variable expected_sum : unsigned(15 downto 0) := (others => '0');
    variable actual_sum : unsigned(15 downto 0) := (others => '0');

    procedure fail(message: string) is
    begin
      report "JEDEC file """ & path & """: " & message
        severity failure;
    end procedure;

    impure function is_space(c: character) return boolean is
    begin
      return c = ' ' or c = HT or c = CR or c = LF;
    end function;

    -- Value of a decimal or hexadecimal digit, or -1 if it isn't one.
    function digit_value(c: character) return integer is
    begin
      case c is
        when '0' to '9' => return character'pos(c) - character'pos('0');
        when 'A' to 'F' => return character'pos(c) - character'pos('A') + 10;
        when 'a' to 'f' => return character'pos(c) - character'pos('a') + 10;
        when others => return -1;
      end case;
    end function;

    function to_fuse(c: character) return std_ulogic is
    begin
      if c = '1' then
        return '1';
      else
        return '0';
      end if;
    end function;

    procedure decimal_digit(c: character; value: inout natural) is
    begin
      if digit_value(c) < 0 or digit_value(c) > 9 or value > 99999 then
        fail("invalid number");
      end if;
      value := value * 10 + digit_value(c);
      has_digits := true;
    end procedure;

    procedure check_fuse_count is
    begin
      if fuse_count = LOGIC_FUSES + SIGNATURE_FUSES + 1 then
        fail("power-down mode is not supported");
      elsif fuse_count /= LOGIC_FUSES and
            fuse_count /= LOGIC_FUSES + SIGNATURE_FUSES then
        fail("fuse count is " & integer'image(fuse_count) &
          ", which doesn't match this device");
      end if;
    end procedure;

    procedure next_character(c: character) is
    begin
      if c = ETX then
        -- Only the transmission checksum is left, which isn't checked.
        state := done;

      elsif c = '*' then
        state := field_start;

      else
        case state is
          when header | skip_field | done =>
            null;

          when field_start =>
            has_digits := false;
            if is_space(c) then
              null;
            elsif c = 'Q' then
              state := q_field;
            elsif c = 'F' then
              state := default_field;
            elsif c = 'L' then
              check_fuse_count;
              address := 0;
              state := address_field;
            elsif c = 'C' then
              expected_sum := (others => '0');
              has_checksum := true;
              state := checksum_field;
            else
              state := skip_field;
            end if;

          when q_field =>
            if c = 'F' then
              fuse_count := 0;
              state := fuse_count_field;
            else
              state := skip_field;
            end if;

          when fuse_count_field =>
            if not is_space(c) then
              decimal_digit(c, fuse_count);
            end if;

          when default_field =>
            if c = '0' or c = '1' then
              default_fuse := to_fuse(c);
            elsif not is_space(c) then
              fail("invalid default fuse value");
            end if;

          when address_field =>
            if not is_space(c) then
              decimal_digit(c, address);
            elsif has_digits then
              state := data_field;
            end if;

          when data_field =>
            if c = '0' or c = '1' then
              if address > fuses'high then
                fail("fuse number " & integer'image(address) &
                  " is out of range");
              end if;
              fuses(address) := to_fuse(c);
              address := address + 1;
            elsif not is_space(c) then
              fail("invalid fuse value");
            end if;

          when checksum_field =>
            if digit_value(c) >= 0 then
              expected_sum := expected_sum(11 downto 0) &
                to_unsigned(digit_value(c), 4);
            elsif not is_space(c) then
              fail("invalid checksum");
            end if;
        end case;
      end if;
    end procedure;
  begin
    file_open(status, jed, path, read_mode);
    if status /= open_ok then
      fail("cannot open file");
      return fuses;
    end if;

    while state /= done and not endfile(jed) loop
      readline(jed, buf);
      for k in buf'range loop
        next_character(buf(k));
      end loop;
      next_character(LF);
    end loop;
    file_close(jed);

    check_fuse_count;

    for k in fuse_count to fuses'high loop
      if fuses(k) /= 'U' then
        fail("fuse number " & integer'image(k) & " is out of range");
      end if;
    end loop;

    -- Fill in unlisted fuses, and compute the checksum, which is the sum of
    -- all fuses taken as bytes, with the lowest fuse number in bit 0.
    for k in 0 to fuse_count - 1 loop
      if fuses(k) = 'U' then
        fuses(k) := default_fuse;
      end if;
      if fuses(k) = 'U' then
        fail("fuse number " & integer'image(k) & " has no value");
      elsif fuses(k) = '1' then
        actual_sum := actual_sum + 2**(k mod 8);
      end if;
    end loop;

    if not has_checksum then
      report "JEDEC file """ & path & """: no fuse checksum"
        severity warning;
    elsif actual_sum /= expected_sum then
      fail("fuse checksum is " & to_hstring(actual_sum) &
        ", expected " & to_hstring(expected_sum));
    end if;

    return fuses;
  end function;

  ------------------------------------------------------------------------------
  -- Decoded logic

  -- A product term is a list of the array columns that are connected to it.
  type column_array is array(0 to INPUT_COUNT-1) of natural range 0 to INPUT_COUNT*2-1;
  type term_type is record
    always_false : boolean;
    count : natural range 0 to INPUT_COUNT;
    columns : column_array;
  end record;
  type term_array is array(0 to ROW_COUNT-1) of term_type;

  type cell_type is record
    enable_row : natural;
    first_row : natural;
    last_row : natural;
    active_high : boolean;
    registered : boolean;
  end record;
  type cell_array is array(0 to CELL_COUNT-1) of cell_type;

  type logic_type is record
    terms : term_array;
    cells : cell_array;
    any_registered : boolean;
  end record;

  function decode(fuses: fuse_map) return logic_type is
    variable decoded : logic_type;
    variable row : natural;
    variable true_fuse, complement_fuse : std_ulogic;
  begin
    for r in 0 to ROW_COUNT-1 loop
      decoded.terms(r) := (false, 0, (others => 0));
      for k in 0 to INPUT_COUNT-1 loop
        true_fuse := fuses((r * INPUT_COUNT + k) * 2);
        complement_fuse := fuses((r * INPUT_COUNT + k) * 2 + 1);
        if true_fuse = '0' and complement_fuse = '0' then
          decoded.terms(r).always_false := true;
        elsif true_fuse = '0' then
          decoded.terms(r).columns(decoded.terms(r).count) := k * 2;
          decoded.terms(r).count := decoded.terms(r).count + 1;
        elsif complement_fuse = '0' then
          decoded.terms(r).columns(decoded.terms(r).count) := k * 2 + 1;
          decoded.terms(r).count := decoded.terms(r).count + 1;
        end if;
      end loop;
    end loop;

    row := AR_ROW + 1;
    decoded.any_registered := false;
    for c in 0 to CELL_COUNT-1 loop
      decoded.cells(c).enable_row := row;
      decoded.cells(c).first_row := row + 1;
      decoded.cells(c).last_row := row + TERM_COUNTS(c);
      decoded.cells(c).active_high := fuses(CONFIG_FUSES + c * 2) = '1';
      decoded.cells(c).registered := fuses(CONFIG_FUSES + c * 2 + 1) = '0';
      decoded.any_registered := decoded.any_registered or decoded.cells(c).registered;
      row := row + TERM_COUNTS(c) + 1;
    end loop;

    return decoded;
  end function;

  constant LOGIC : logic_type := decode(load_fuses(JED_FILE));

  -- Array inputs, in the order of the array columns: pin 1, 23, 2, 22, ...,
  -- 10, 14, 11, 13.
  subtype input_vector is std_ulogic_vector(0 to INPUT_COUNT-1);

  function product(row: natural; inputs: input_vector) return std_ulogic is
    variable result : std_ulogic := '1';
    variable column : natural;
  begin
    if LOGIC.terms(row).always_false then
      return '0';
    end if;
    for k in 0 to LOGIC.terms(row).count - 1 loop
      column := LOGIC.terms(row).columns(k);
      if column mod 2 = 0 then
        result := result and inputs(column / 2);
      else
        result := result and not inputs(column / 2);
      end if;
      exit when result = '0';
    end loop;
    return result;
  end function;

  function sum(cell: natural; inputs: input_vector) return std_ulogic is
    variable result : std_ulogic := '0';
  begin
    for row in LOGIC.cells(cell).first_row to LOGIC.cells(cell).last_row loop
      result := result or product(row, inputs);
      exit when result = '1';
    end loop;
    return result;
  end function;

  procedure check_timing(name: string; actual, required: Time) is
  begin
    assert actual >= required
      report name & " = " & Time'image(actual) & " < " & Time'image(required)
      severity error;
  end procedure;

  -- Register feedback into the array, which is the complement of the register
  signal feedback : std_ulogic_vector(0 to CELL_COUNT-1) := (others => '1');
begin
  process ( CLK, I, I13, IO, feedback )
    -- Stands for the distant past, for inputs that have never changed.
    constant long_ago : Time := -1 ms;

    -- A level that is sampled by the clock, along with the level that it had
    -- before the present instant. Since the hold time is zero, inputs may change
    -- at the same instant as the clock edge, which then samples the old level.
    type sampled_type is record
      level, old_level : std_ulogic;
      change_time, old_change_time : Time;
    end record;
    type sampled_array is array(0 to CELL_COUNT-1) of sampled_type;
    type time_array is array(0 to CELL_COUNT-1) of Time;

    procedure update(s: inout sampled_type; level: std_ulogic) is
    begin
      if level /= s.level then
        if s.change_time /= now then
          s.old_level := s.level;
          s.old_change_time := s.change_time;
        end if;
        s.level := level;
        s.change_time := now;
      end if;
    end procedure;

    procedure sample(
      s: sampled_type; level: out std_ulogic; stable_time: out Time) is
    begin
      if s.change_time = now then
        level := s.old_level;
        stable_time := now - s.old_change_time;
      else
        level := s.level;
        stable_time := now - s.change_time;
      end if;
    end procedure;

    -- Pin-keeper circuits hold the last level of a pin that isn't being driven.
    procedure update_pin(held: inout std_ulogic; pin: std_ulogic) is
    begin
      if pin /= 'Z' then
        held := to_x01(pin);
      end if;
    end procedure;

    variable first_run : boolean := true;
    variable inputs : input_vector := (others => 'X');
    variable clock, last_clock : std_ulogic := 'X';
    variable clock_time : Time := long_ago;
    variable reset, last_reset : std_ulogic := '0';
    variable reset_start, reset_end : Time := long_ago;

    -- Synchronous preset term, and the sum of the logic terms of each cell
    variable preset : sampled_type := ('X', 'X', long_ago, long_ago);
    variable sums : sampled_array := (others => ('X', 'X', long_ago, long_ago));
    variable level, preset_level : std_ulogic;
    variable stable_time : Time;

    -- Registers are reset during power-up.
    variable reg, last_reg : std_ulogic_vector(0 to CELL_COUNT-1) := (others => '0');
    variable reg_delay : Time;

    -- Output levels and enables, and when their latest change takes effect
    variable value : std_ulogic;
    variable enable : std_ulogic;
    variable last_value : std_ulogic_vector(0 to CELL_COUNT-1) := (others => 'X');
    variable last_enable : std_ulogic_vector(0 to CELL_COUNT-1) := (others => '0');
    variable value_due, enable_due : time_array := (others => 0 ns);
  begin
    -- Update the array inputs. Registered macrocells feed back the register,
    -- and combinatorial ones the pin, which may also be driven from outside.
    update_pin(inputs(0), CLK);
    for k in 2 to 11 loop
      update_pin(inputs((k - 1) * 2), I(k));
    end loop;
    update_pin(inputs(21), I13);
    for c in 0 to CELL_COUNT-1 loop
      if LOGIC.cells(c).registered then
        inputs(c * 2 + 1) := feedback(c);
      else
        update_pin(inputs(c * 2 + 1), IO(23 - c));
      end if;
    end loop;

    -- Evaluate the logic.
    reset := product(AR_ROW, inputs);
    update(preset, product(SP_ROW, inputs));
    for c in 0 to CELL_COUNT-1 loop
      update(sums(c), sum(c, inputs));
    end loop;

    -- Update the registers.
    clock := inputs(0);
    if LOGIC.any_registered then
      if clock /= last_clock then
        if not is_x(last_clock) then
          check_timing("clock width: t_W", now - clock_time, t_W);
        end if;
        clock_time := now;
      end if;

      if reset = '1' and last_reset /= '1' then
        reset_start := now;
      elsif reset /= '1' and last_reset = '1' then
        check_timing("asynchronous reset width: t_AW",
          now - reset_start, t_AW);
        reset_end := now;
      end if;

      if reset = '1' then
        reg := (others => '0');
        reg_delay := t_AP;

      elsif last_clock = '0' and clock = '1' then
        check_timing("asynchronous reset recovery time: t_AR",
          now - reset_end, t_AR);

        sample(preset, preset_level, stable_time);
        if preset_level = '0' then
          check_timing("synchronous preset recovery time: t_SPR",
            stable_time, t_SPR);
        else
          check_timing("synchronous preset setup time: t_SP",
            stable_time, t_SP);
        end if;

        for c in 0 to CELL_COUNT-1 loop
          if LOGIC.cells(c).registered then
            sample(sums(c), level, stable_time);
            if preset_level /= '1' then
              check_timing("setup time of pin " & integer'image(23 - c) &
                " logic: t_S", stable_time, t_S);
            end if;
            reg(c) := level or preset_level;
          end if;
        end loop;
        reg_delay := t_CO;
      end if;
    end if;

    for c in 0 to CELL_COUNT-1 loop
      -- Update the register feedback.
      if reg(c) /= last_reg(c) then
        if reset = '1' then
          feedback(c) <= transport not reg(c) after t_AP;
        else
          feedback(c) <= transport not reg(c) after t_CF;
        end if;
      end if;

      -- Update the output.
      if LOGIC.cells(c).registered then
        value := reg(c);
      else
        value := sums(c).level;
      end if;
      if not LOGIC.cells(c).active_high then
        value := not value;
      end if;
      enable := product(LOGIC.cells(c).enable_row, inputs);

      if value /= last_value(c) and not first_run then
        if LOGIC.cells(c).registered then
          value_due(c) := now + reg_delay;
        else
          value_due(c) := now + t_PD;
        end if;
      end if;

      if value /= last_value(c) or enable /= last_enable(c) then
        if enable /= '0' then
          if last_enable(c) = '0' and not first_run then
            enable_due(c) := now + t_EA;
          end if;
          if enable = '1' then
            level := value;
          else
            level := 'X';
          end if;
          IO(23 - c) <= transport level
            after maximum(0 ns, maximum(value_due(c), enable_due(c)) - now);
        elsif last_enable(c) /= '0' then
          IO(23 - c) <= transport 'Z' after t_ER;
        end if;
      end if;

      last_value(c) := value;
      last_enable(c) := enable;
    end loop;

    last_reg := reg;
    last_clock := clock;
    last_reset := reset;
    first_run := false;
  end process;
end architecture behavioral;
