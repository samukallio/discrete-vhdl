library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- AS6C6264 Test Bench --------------------------------------------------------

entity AS6C6264_test is
  generic (
    -- Finish with a write pulse that is too short. The simulation must then
    -- report exactly one error, about t_WP.
    constant VIOLATE_TIMING: boolean := false);
end entity AS6C6264_test;

architecture main of AS6C6264_test is
  signal address: unsigned(12 downto 0);
  signal data: std_logic_vector(7 downto 0);
  signal WE, CE, CE2, OE: std_ulogic;

  signal video_address: unsigned(12 downto 0);
  signal video_data: std_logic_vector(7 downto 0);
  signal video_WE, video_OE: std_ulogic;

  -- Test data, which differs between addresses that differ in any one bit
  function to_data(addr : natural) return std_logic_vector is
    variable bits : unsigned(23 downto 0) := to_unsigned(addr, 24);
  begin
    return std_logic_vector(
      bits(7 downto 0) + shift_left(bits(15 downto 8), 1) +
      bits(15 downto 8) + shift_left(bits(23 downto 16), 4) +
      bits(23 downto 16) + 1);
  end function;
begin
  sram: entity work.AS6C6264(behavioral)
    port map (
      address => address,
      data => data,
      WE => WE,
      CE => CE,
      CE2 => CE2,
      OE => OE);

  -- Always selected, and controlled by only WE and OE
  video_sram: entity work.AS6C6264(behavioral)
    port map (
      address => video_address,
      data => video_data,
      WE => video_WE,
      CE => '0',
      CE2 => '1',
      OE => video_OE);

  process
    -- Write to an address using CE, with WE active throughout
    procedure write (addr : natural; value : std_logic_vector(7 downto 0)) is
    begin
      address <= to_unsigned(addr, 13);
      data <= value;
      WE <= '0';
      CE <= '0';
      wait for 50 ns;
      CE <= '1';
      WE <= '1';
      wait for 5 ns;
      data <= "ZZZZZZZZ";
    end procedure;

    -- Read from an address using CE, with OE active throughout
    procedure check_read (
      addr : natural;
      expected : std_logic_vector(7 downto 0)) is
    begin
      address <= to_unsigned(addr, 13);
      OE <= '0';
      CE <= '0';
      wait for 55 ns;
      assert data = expected
        report "read " & to_hstring(data) & " from address " &
          integer'image(addr) & ", expected " & to_hstring(expected)
        severity error;
      CE <= '1';
      wait for 20 ns;
      assert data = "ZZZZZZZZ";
      OE <= '1';
    end procedure;
  begin
    -- Initialize
    CE <= '1';
    CE2 <= '1';
    OE <= '1';
    WE <= '1';
    data <= "ZZZZZZZZ";
    video_OE <= '1';
    video_WE <= '1';
    video_data <= "ZZZZZZZZ";
    wait for 100 ns;
    assert data = "ZZZZZZZZ";
    assert video_data = "ZZZZZZZZ";

    -- Write to and read from addresses that exercise all address lines
    write(0, to_data(0));
    write(2**13-1, to_data(2**13-1));
    for i in 0 to 12 loop
      write(2**i, to_data(2**i));
    end loop;
    check_read(0, to_data(0));
    check_read(2**13-1, to_data(2**13-1));
    for i in 0 to 12 loop
      check_read(2**i, to_data(2**i));
    end loop;

    -- Memory that hasn't been written to is uninitialized
    check_read(3, "UUUUUUUU");

    -- Writes are ignored while CE = 1
    address <= to_unsigned(1, 13);
    data <= X"EE";
    WE <= '0';
    wait for 60 ns;
    WE <= '1';
    wait for 5 ns;
    data <= "ZZZZZZZZ";
    check_read(1, to_data(1));

    -- CE to output timing, with the address and OE already stable
    OE <= '0';
    wait for 100 ns;
    CE <= '0';
    wait for 9 ns;
    assert data = "ZZZZZZZZ";
    wait for 1 ns;
    assert data = "XXXXXXXX";
    wait for 44 ns;
    assert data = "XXXXXXXX";
    wait for 1 ns;
    assert data = to_data(1);
    CE <= '1';
    wait for 19 ns;
    assert data = to_data(1);
    wait for 1 ns;
    assert data = "ZZZZZZZZ";

    -- CE2 disables and enables the outputs with the same timing as CE
    CE <= '0';
    wait for 55 ns;
    assert data = to_data(1);
    CE2 <= '0';
    wait for 19 ns;
    assert data = to_data(1);
    wait for 1 ns;
    assert data = "ZZZZZZZZ";
    CE2 <= '1';
    wait for 54 ns;
    assert data = "XXXXXXXX";
    wait for 1 ns;
    assert data = to_data(1);
    OE <= '1';
    wait for 20 ns;

    -- Writes are ignored while CE2 = 0
    CE2 <= '0';
    data <= X"EE";
    WE <= '0';
    wait for 60 ns;
    WE <= '1';
    wait for 5 ns;
    data <= "ZZZZZZZZ";
    CE <= '1';
    CE2 <= '1';
    check_read(1, to_data(1));

    -- Write controlled by CE2
    CE <= '0';
    CE2 <= '0';
    address <= to_unsigned(1, 13);
    data <= X"D5";
    WE <= '0';
    wait for 10 ns;
    CE2 <= '1';
    wait for 50 ns;
    CE2 <= '0';
    wait for 5 ns;
    WE <= '1';
    CE <= '1';
    CE2 <= '1';
    data <= "ZZZZZZZZ";
    wait for 20 ns;
    check_read(1, X"D5");

    -- Fill 256 bytes by pulsing WE, with CE always active
    for i in 0 to 255 loop
      video_address <= to_unsigned(4096 + i, 13);
      video_data <= to_data(4096 + i);
      video_WE <= '0';
      wait for 50 ns;
      video_WE <= '1';
      wait for 5 ns;
    end loop;
    video_data <= "ZZZZZZZZ";
    wait for 50 ns;

    -- OE to output timing
    video_OE <= '0';
    wait for 4 ns;
    assert video_data = "ZZZZZZZZ";
    wait for 1 ns;
    assert video_data = "XXXXXXXX";
    wait for 24 ns;
    assert video_data = "XXXXXXXX";
    wait for 1 ns;
    assert video_data = to_data(4096 + 255);

    -- Back-to-back reads where only the address changes
    for i in 0 to 255 loop
      video_address <= to_unsigned(4096 + i, 13);
      wait for 9 ns;
      assert video_data = to_data(4096 + (i - 1) mod 256);
      wait for 1 ns;
      assert video_data = "XXXXXXXX";
      wait for 44 ns;
      assert video_data = "XXXXXXXX";
      wait for 1 ns;
      assert video_data = to_data(4096 + i);
    end loop;

    -- Write between two reads, turning the bus around with OE
    video_OE <= '1';
    wait for 19 ns;
    assert video_data = to_data(4096 + 255);
    wait for 1 ns;
    assert video_data = "ZZZZZZZZ";
    video_address <= to_unsigned(4096 + 7, 13);
    video_data <= X"A5";
    video_WE <= '0';
    wait for 50 ns;
    video_WE <= '1';
    wait for 5 ns;
    video_data <= "ZZZZZZZZ";
    video_OE <= '0';
    wait for 55 ns;
    assert video_data = X"A5";
    video_address <= to_unsigned(4096 + 8, 13);
    wait for 55 ns;
    assert video_data = to_data(4096 + 8);
    video_OE <= '1';
    wait for 55 ns;

    -- Violate t_WP
    if VIOLATE_TIMING then
      video_address <= to_unsigned(4096, 13);
      video_data <= X"77";
      wait for 20 ns;
      video_WE <= '0';
      wait for 44 ns;
      video_WE <= '1';
      wait for 5 ns;
      video_data <= "ZZZZZZZZ";
    end if;

    -- Done
    report "AS6C6264 tests complete" severity note;
    wait;
  end process;
end architecture main;
