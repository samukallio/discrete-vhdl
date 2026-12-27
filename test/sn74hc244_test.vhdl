library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC244 Test Bench -------------------------------------------------------

entity sn74hc244_test is
end entity sn74hc244_test;

architecture behavior of sn74hc244_test is
  signal OE1, OE2 : std_ulogic;
  signal A1, A2 : std_ulogic_vector(3 downto 0);
  signal Y1, Y2 : std_logic_vector(3 downto 0);
begin
  dut: entity work.SN74HC244(behavioral)
    port map (
      OE1 => OE1,
      OE2 => OE2,
      A1 => A1,
      A2 => A2,
      Y1 => Y1,
      Y2 => Y2);

  process
    -- Exercise one half of the chip, checking that the other half stays off.
    procedure check_half (
      signal OE : out std_ulogic;
      signal A : out std_ulogic_vector(3 downto 0);
      signal Y : in std_logic_vector(3 downto 0);
      signal Y_other : in std_logic_vector(3 downto 0)) is
    begin
      -- Input changes don't reach a disabled output
      A <= "1010";
      wait for 100 ns;
      assert Y = "ZZZZ";

      -- Enable
      OE <= '0';
      wait for 37 ns;
      assert Y = "ZZZZ";
      wait for 1 ns;
      assert Y = "1010";
      assert Y_other = "ZZZZ";

      -- Input to output
      A <= "0011";
      wait for 28 ns;
      assert Y = "1010";
      wait for 1 ns;
      assert Y = "0011";
      assert Y_other = "ZZZZ";

      -- Disable
      OE <= '1';
      wait for 37 ns;
      assert Y = "0011";
      wait for 1 ns;
      assert Y = "ZZZZ";
    end procedure;
  begin
    -- Initialize
    OE1 <= '1';
    OE2 <= '1';
    A1 <= "0000";
    A2 <= "0000";
    Y1 <= "ZZZZ";
    Y2 <= "ZZZZ";
    wait for 100 ns;
    assert Y1 = "ZZZZ";
    assert Y2 = "ZZZZ";

    check_half(OE1, A1, Y1, Y2);
    check_half(OE2, A2, Y2, Y1);

    -- Another device can drive the bus while the outputs are disabled
    Y1 <= "0110";
    Y2 <= "1001";
    wait for 1 ns;
    assert Y1 = "0110";
    assert Y2 = "1001";

    --
    report "SN74HC244 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
