library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- AT28C256 Test Bench --------------------------------------------------------
--
-- Uses two files from TEST_DIR:
--
--   at28c64b_test_short.bin  256 bytes. The byte at address A is 255 - A.
--   at28c256_test_long.bin   32776 bytes. The byte at address A is
--                            (A + A / 256) mod 256 for the first 32768 bytes,
--                            and the rest are not all zero, which the model
--                            must report as a note.

entity at28c256_test is
  generic (
    constant TEST_DIR: string := "test/";

    -- Finish by attempting to write to the chip. The simulation must then report
    -- exactly one error.
    constant ATTEMPT_WRITE: boolean := false);
end entity at28c256_test;

architecture behavior of at28c256_test is
  signal address : unsigned(14 downto 0);
  signal CE, OE, WE : std_ulogic;
  signal short_data, long_data, empty_data : std_logic_vector(7 downto 0);

  function short_byte(addr : natural) return std_logic_vector is
  begin
    if addr < 256 then
      return std_logic_vector(to_unsigned(255 - addr, 8));
    else
      return X"FF";
    end if;
  end function;

  function long_byte(addr : natural) return std_logic_vector is
  begin
    return std_logic_vector(to_unsigned((addr + addr / 256) mod 256, 8));
  end function;
begin
  short_rom: entity work.AT28C256(behavioral)
    generic map (
      BIN_FILE => TEST_DIR & "at28c64b_test_short.bin")
    port map (
      address => address,
      data => short_data,
      CE => CE,
      OE => OE,
      WE => WE);

  long_rom: entity work.AT28C256(behavioral)
    generic map (
      BIN_FILE => TEST_DIR & "at28c256_test_long.bin")
    port map (
      address => address,
      data => long_data,
      CE => CE,
      OE => OE);

  -- Erased, and always reading
  empty_rom: entity work.AT28C256(behavioral)
    port map (
      address => address,
      data => empty_data,
      CE => '0',
      OE => '0');

  process
  begin
    -- Initialize
    address <= to_unsigned(0, 15);
    CE <= '1';
    OE <= '1';
    WE <= '1';
    wait for 200 ns;
    assert long_data = "ZZZZZZZZ";

    -- Only one of CE and OE is active
    CE <= '0';
    wait for 200 ns;
    assert long_data = "ZZZZZZZZ";
    CE <= '1';
    OE <= '0';
    wait for 200 ns;
    assert long_data = "ZZZZZZZZ";

    -- Check the entire contents, changing only the address
    CE <= '0';
    for i in 0 to 32767 loop
      address <= to_unsigned(i, 15);
      wait for 150 ns;
      assert short_data = short_byte(i)
        report "short file: read " & to_hstring(short_data) &
          " from address " & integer'image(i)
        severity error;
      assert long_data = long_byte(i)
        report "long file: read " & to_hstring(long_data) &
          " from address " & integer'image(i)
        severity error;
      assert empty_data = X"FF";
    end loop;

    -- Address to output timing
    address <= to_unsigned(16#4123#, 15);
    wait for 1 ns;
    assert long_data = "XXXXXXXX";
    wait for 148 ns;
    assert long_data = "XXXXXXXX";
    wait for 1 ns;
    assert long_data = X"64";

    -- An address that changes again before t_ACC never reaches the output
    address <= to_unsigned(16#0200#, 15);
    wait for 100 ns;
    address <= to_unsigned(16#0300#, 15);
    wait for 149 ns;
    assert long_data = "XXXXXXXX";
    wait for 1 ns;
    assert long_data = X"03";

    -- OE to output timing
    OE <= '1';
    wait for 49 ns;
    assert long_data = X"03";
    wait for 1 ns;
    assert long_data = "ZZZZZZZZ";
    wait for 150 ns;
    OE <= '0';
    wait for 69 ns;
    assert long_data = "XXXXXXXX";
    wait for 1 ns;
    assert long_data = X"03";

    -- CE to output timing
    CE <= '1';
    wait for 49 ns;
    assert long_data = X"03";
    wait for 1 ns;
    assert long_data = "ZZZZZZZZ";
    wait for 150 ns;
    CE <= '0';
    wait for 149 ns;
    assert long_data = "XXXXXXXX";
    wait for 1 ns;
    assert long_data = X"03";

    -- The outputs float t_DF after the first of CE and OE becomes inactive
    CE <= '1';
    wait for 30 ns;
    OE <= '1';
    wait for 20 ns;
    assert long_data = "ZZZZZZZZ";
    wait for 150 ns;

    -- The latest of the three access times applies
    address <= to_unsigned(16#7FFF#, 15);
    wait for 50 ns;
    CE <= '0';
    wait for 100 ns;
    OE <= '0';
    wait for 49 ns;
    assert long_data = "XXXXXXXX";
    wait for 20 ns;
    assert long_data = "XXXXXXXX";
    wait for 1 ns;
    assert long_data = X"7E";

    -- Reading from an unknown address
    address <= (others => 'X');
    wait for 150 ns;
    assert long_data = "XXXXXXXX";
    address <= to_unsigned(0, 15);
    wait for 150 ns;
    assert long_data = X"00";

    -- WE has no effect while OE is active, or while CE is inactive
    WE <= '0';
    wait for 150 ns;
    WE <= '1';
    CE <= '1';
    wait for 50 ns;
    OE <= '1';
    WE <= '0';
    wait for 150 ns;
    WE <= '1';
    wait for 50 ns;

    -- Attempt to write
    if ATTEMPT_WRITE then
      CE <= '0';
      wait for 10 ns;
      WE <= '0';
      wait for 100 ns;
      WE <= '1';
      wait for 50 ns;
    end if;

    --
    report "AT28C256 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
