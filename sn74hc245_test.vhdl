library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC245 Test Bench -------------------------------------------------------

entity sn74hc245_test is
end entity sn74hc245_test;

architecture behavior of sn74hc245_test is
  signal OE : std_ulogic;
  signal DIR : std_ulogic;
  signal A, B : std_logic_vector(7 downto 0);
begin
  dut: entity work.SN74HC245(behavioral)
    port map (
      OE => OE,
      DIR => DIR,
      A => A,
      B => B);

  process
  begin
    -- Initialize
    OE <= '1';
    DIR <= '1';
    A <= "ZZZZZZZZ";
    B <= "ZZZZZZZZ";
    wait for 100 ns;
    assert A = "ZZZZZZZZ";
    assert B = "ZZZZZZZZ";

    -- Input changes don't reach a disabled output
    A <= X"5A";
    wait for 100 ns;
    assert A = X"5A";
    assert B = "ZZZZZZZZ";

    -- Enable, A to B
    OE <= '0';
    wait for 57 ns;
    assert B = "ZZZZZZZZ";
    wait for 1 ns;
    assert B = X"5A";

    A <= X"C3";
    wait for 25 ns;
    assert B = X"5A";
    wait for 1 ns;
    assert B = X"C3";
    assert A = X"C3";

    -- Reverse direction while enabled: B must be released
    A <= "ZZZZZZZZ";
    DIR <= '0';
    wait for 49 ns;
    assert B = X"C3";
    wait for 1 ns;
    assert B = "ZZZZZZZZ";

    -- B to A
    B <= X"96";
    wait for 26 ns;
    assert A = X"96";
    assert B = X"96";

    B <= X"69";
    wait for 25 ns;
    assert A = X"96";
    wait for 1 ns;
    assert A = X"69";
    assert B = X"69";

    -- Disable
    OE <= '1';
    wait for 49 ns;
    assert A = X"69";
    wait for 1 ns;
    assert A = "ZZZZZZZZ";

    -- Neither side is driven or passed through while disabled
    B <= "ZZZZZZZZ";
    A <= X"F0";
    wait for 100 ns;
    assert A = X"F0";
    assert B = "ZZZZZZZZ";

    -- Reverse direction while disabled, then enable
    DIR <= '1';
    wait for 100 ns;
    assert B = "ZZZZZZZZ";
    OE <= '0';
    wait for 58 ns;
    assert B = X"F0";

    --
    report "SN74HC245 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
