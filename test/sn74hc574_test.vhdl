library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC574 Test Bench -------------------------------------------------------

entity sn74hc574_test is
end entity sn74hc574_test;

architecture behavior of sn74hc574_test is
  signal CLK, OE : std_ulogic;
  signal D : std_ulogic_vector(7 downto 0);
  signal Q : std_logic_vector(7 downto 0);
begin
  dut: entity work.SN74HC574(behavioral)
    port map (
      CLK => CLK,
      OE => OE,
      D => D,
      Q => Q);

  process
    variable expected, previous : std_ulogic_vector(7 downto 0);
  begin
    -- Initialize: disabled
    CLK <= '0';
    OE <= '1';
    D <= X"A5";
    wait for 100 ns;
    assert Q = "ZZZZZZZZ";

    -- The register can be written while the outputs are disabled
    CLK <= '1';
    wait for 50 ns;
    assert Q = "ZZZZZZZZ";
    CLK <= '0';
    wait for 50 ns;

    -- Enable
    OE <= '0';
    wait for 29 ns;
    assert Q = "ZZZZZZZZ";
    wait for 1 ns;
    assert Q = X"A5";

    -- Propagation delay
    previous := X"A5";
    for i in 0 to 7 loop
      expected := (others => '0');
      expected(i) := '1';
      D <= expected;
      wait for 20 ns;
      CLK <= '1';
      wait for 5 ns;

      -- Only the rising edge loads the register
      D <= X"FF";
      wait for 30 ns;
      assert Q = previous;
      wait for 1 ns;
      assert Q = expected;
      CLK <= '0';
      wait for 50 ns;
      assert Q = expected;
      previous := expected;
    end loop;

    -- Disable
    OE <= '1';
    wait for 29 ns;
    assert Q = X"80";
    wait for 1 ns;
    assert Q = "ZZZZZZZZ";

    --
    report "SN74HC574 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
