library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC259 Test Bench -------------------------------------------------------

entity sn74hc259_test is
end entity sn74hc259_test;

architecture behavior of sn74hc259_test is
  signal S : unsigned(2 downto 0);
  signal D, G, CLR : std_ulogic;
  signal Q : std_ulogic_vector(7 downto 0);
begin
  dut: entity work.SN74HC259(behavioral)
    port map (
      S => S,
      D => D,
      G => G,
      CLR => CLR,
      Q => Q);

  process
    variable expected : std_ulogic_vector(7 downto 0);
  begin
    -- Initialize: clear
    S <= "000";
    D <= '1';
    G <= '1';
    CLR <= '0';
    wait for 100 ns;
    assert Q = "00000000";
    CLR <= '1';
    wait for 50 ns;

    -- Set, then reset, each latch
    expected := "00000000";
    for value in std_ulogic range '0' to '1' loop
      for i in 0 to 7 loop
        S <= to_unsigned(i, 3);
        D <= not value;
        wait for 20 ns;
        G <= '0';
        wait for 33 ns;
        assert Q = expected;
        wait for 1 ns;
        expected(i) := not value;
        assert Q = expected;
        G <= '1';
        wait for 20 ns;

        -- D is ignored while G is high
        D <= value;
        wait for 50 ns;
        assert Q = expected;
      end loop;
    end loop;

    -- The addressed output follows D while G is low
    S <= "101";
    D <= '0';
    wait for 20 ns;
    G <= '0';
    wait for 50 ns;
    D <= '1';
    wait for 25 ns;
    assert Q = "00000000";
    wait for 1 ns;
    assert Q = "00100000";
    G <= '1';
    wait for 50 ns;

    -- Clear
    CLR <= '0';
    wait for 29 ns;
    assert Q = "00100000";
    wait for 1 ns;
    assert Q = "00000000";

    -- Demultiplexer: G and CLR are both low
    G <= '0';
    wait for 34 ns;
    assert Q = "00100000";
    for i in 0 to 7 loop
      expected := Q;
      S <= to_unsigned(i, 3);
      wait for 39 ns;
      assert Q = expected;
      wait for 1 ns;
      expected := "00000000";
      expected(i) := '1';
      assert Q = expected;
    end loop;
    D <= '0';
    wait for 26 ns;
    assert Q = "00000000";
    D <= '1';
    wait for 26 ns;
    assert Q = "10000000";

    -- Back to clearing all latches
    G <= '1';
    wait for 34 ns;
    assert Q = "00000000";

    --
    report "SN74HC259 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
