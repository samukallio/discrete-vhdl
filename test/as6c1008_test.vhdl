library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- AS6C1008 Test Bench --------------------------------------------------------

entity AS6C1008_test is
end entity AS6C1008_test;

architecture main of AS6C1008_test is
  signal address: unsigned(16 downto 0);
  signal data: std_logic_vector(7 downto 0);
  signal WE, CE, CE2, OE: std_ulogic;

  signal pattern_address: unsigned(16 downto 0);
  signal pattern_data: std_logic_vector(7 downto 0);
begin
  sram: entity work.AS6C1008(behavioral)
    port map (
      address => address,
      data => data,
      WE => WE,
      CE => CE,
      CE2 => CE2,
      OE => OE);

  -- Always reading, with CE2 left unconnected
  pattern_sram: entity work.AS6C1008(behavioral)
    generic map (
      INIT_PATTERN => true)
    port map (
      address => pattern_address,
      data => pattern_data,
      WE => '1',
      CE => '0',
      OE => '0');

  process
    -- Read from an address and check the result, leaving the outputs disabled
    procedure check_read (
      addr : natural;
      expected : std_logic_vector(7 downto 0)) is
    begin
      address <= to_unsigned(addr, 17);
      OE <= '0';
      wait for 55 ns;
      assert data = expected
        report "read " & to_hstring(data) & " from address " &
          integer'image(addr) & ", expected " & to_hstring(expected)
        severity error;
      OE <= '1';
      wait for 20 ns;
      assert data = "ZZZZZZZZ";
    end procedure;
  begin
    -- Initialize
    CE <= '0';
    CE2 <= '1';
    OE <= '1';
    WE <= '1';
    data <= "ZZZZZZZZ";

    -- The bus isn't driven at startup
    wait for 1 ns;
    assert data = "ZZZZZZZZ";
    wait for 99 ns;

    for i in 0 to 1000 loop
      address <= to_unsigned(i, 17);
      data <= std_ulogic_vector(to_unsigned(i mod 256, 8));
      WE <= '0';
      wait for 50 ns;
      WE <= '1';
      wait for 5 ns;
    end loop;

    data <= "ZZZZZZZZ";
    OE <= '0';
    wait for 100 ns;

    for i in 0 to 1000 loop
      address <= to_unsigned(i, 17);
      wait for 55 ns;
      assert data = std_ulogic_vector(to_unsigned(i mod 256, 8));
    end loop;

    -- Write with OE held low: the new data must appear after the write ends
    address <= to_unsigned(5, 17);
    wait for 55 ns;
    assert data = X"05";
    WE <= '0';
    wait for 20 ns;
    assert data = "ZZZZZZZZ";
    data <= X"A5";
    wait for 30 ns;
    WE <= '1';
    wait for 1 ns;
    data <= "ZZZZZZZZ";
    wait for 4 ns;
    assert data = X"A5";

    OE <= '1';
    wait for 50 ns;

    -- Memory that hasn't been written to is uninitialized
    check_read(2000, "UUUUUUUU");

    -- Reading from an unknown address
    address <= (others => 'X');
    OE <= '0';
    wait for 55 ns;
    assert data = "XXXXXXXX";
    OE <= '1';
    wait for 55 ns;

    -- Address and data may change at the same instant that a write ends
    address <= to_unsigned(32, 17);
    WE <= '0';
    data <= X"5A";
    wait for 55 ns;
    WE <= '1';
    address <= to_unsigned(33, 17);
    data <= X"77";
    wait for 5 ns;
    data <= "ZZZZZZZZ";
    wait for 50 ns;
    check_read(32, X"5A");
    check_read(33, X"21");

    -- Same, but the address and data change one delta cycle before WE
    address <= to_unsigned(34, 17);
    WE <= '0';
    data <= X"A7";
    wait for 55 ns;
    address <= to_unsigned(35, 17);
    data <= X"88";
    wait for 0 ns;
    WE <= '1';
    wait for 5 ns;
    data <= "ZZZZZZZZ";
    wait for 50 ns;
    check_read(34, X"A7");
    check_read(35, X"23");

    -- Write controlled by CE
    CE <= '1';
    WE <= '0';
    address <= to_unsigned(40, 17);
    data <= X"C4";
    wait for 10 ns;
    CE <= '0';
    wait for 50 ns;
    CE <= '1';
    wait for 5 ns;
    WE <= '1';
    CE <= '0';
    data <= "ZZZZZZZZ";
    wait for 50 ns;
    check_read(40, X"C4");

    -- Write controlled by CE2
    CE2 <= '0';
    WE <= '0';
    address <= to_unsigned(41, 17);
    data <= X"D5";
    wait for 10 ns;
    CE2 <= '1';
    wait for 50 ns;
    CE2 <= '0';
    wait for 5 ns;
    WE <= '1';
    CE2 <= '1';
    data <= "ZZZZZZZZ";
    wait for 50 ns;
    check_read(41, X"D5");

    -- Writes are ignored while CE2 = 0
    CE2 <= '0';
    WE <= '0';
    data <= X"EE";
    wait for 60 ns;
    WE <= '1';
    data <= "ZZZZZZZZ";
    wait for 5 ns;
    CE2 <= '1';
    wait for 50 ns;
    check_read(41, X"D5");

    -- CE2 disables and enables the outputs
    OE <= '0';
    wait for 55 ns;
    assert data = X"D5";
    CE2 <= '0';
    wait for 19 ns;
    assert data = X"D5";
    wait for 1 ns;
    assert data = "ZZZZZZZZ";
    CE2 <= '1';
    wait for 9 ns;
    assert data = "ZZZZZZZZ";
    wait for 1 ns;
    assert data = "XXXXXXXX";
    wait for 45 ns;
    assert data = X"D5";

    -- Read the initial test pattern
    pattern_address <= to_unsigned(16#2345#, 17);
    wait for 55 ns;
    assert pattern_data = X"15";

    -- Done
    report "AS6C1008 tests complete" severity note;
    wait;
  end process;
end architecture main;
