library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74AHC573 Test Bench ------------------------------------------------------

entity sn74ahc573_test is
end entity sn74ahc573_test;

architecture behavior of sn74ahc573_test is
  signal OE, LE : std_ulogic;
  signal D : std_ulogic_vector(7 downto 0);
  signal Q : std_logic_vector(7 downto 0);
begin
  dut: entity work.SN74AHC573(behavioral)
    port map (
      OE => OE,
      LE => LE,
      D => D,
      Q => Q);

  process
  begin
    -- Initialize: disabled
    OE <= '1';
    LE <= '1';
    D <= X"A5";
    wait for 100 ns;
    assert Q = "ZZZZZZZZ";

    -- Enable
    OE <= '0';
    wait for 9.6 ns;
    assert Q = "ZZZZZZZZ";
    wait for 0.1 ns;
    assert Q = X"A5";

    -- Transparent while LE is high
    for i in 0 to 7 loop
      D <= (others => '0');
      wait for 10 ns;
      D(i) <= '1';
      wait for 8.7 ns;
      assert Q = X"00";
      wait for 0.1 ns;
      assert to_integer(unsigned(Q)) = 2**i;
    end loop;

    -- Hold while LE is low
    LE <= '0';
    wait for 5 ns;
    D <= X"3C";
    wait for 50 ns;
    assert Q = X"80";

    -- Delay from LE
    LE <= '1';
    wait for 9.6 ns;
    assert Q = X"80";
    wait for 0.1 ns;
    assert Q = X"3C";

    -- Disable
    OE <= '1';
    wait for 9.6 ns;
    assert Q = X"3C";
    wait for 0.1 ns;
    assert Q = "ZZZZZZZZ";

    -- The latches can be written while the outputs are disabled
    D <= X"C3";
    wait for 10 ns;
    LE <= '0';
    wait for 10 ns;
    D <= X"00";
    wait for 10 ns;
    OE <= '0';
    wait for 9.7 ns;
    assert Q = X"C3";

    --
    report "SN74AHC573 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
