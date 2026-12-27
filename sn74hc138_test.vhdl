library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC138 Test Bench -------------------------------------------------------

entity sn74hc138_test is
end entity sn74hc138_test;

architecture behavior of sn74hc138_test is
  signal ABC : unsigned(2 downto 0);
  signal G1, G2A, G2B : std_ulogic;
  signal Y : std_ulogic_vector(7 downto 0);
begin
  dut: entity work.SN74HC138(behavioral)
    port map (
      ABC => ABC,
      G1 => G1,
      G2A => G2A,
      G2B => G2B,
      Y => Y);

  process
    variable enables : std_ulogic_vector(2 downto 0);
    variable expected, previous : std_ulogic_vector(7 downto 0);
  begin
    -- Initialize: disabled
    ABC <= "000";
    G1 <= '0';
    G2A <= '0';
    G2B <= '0';
    wait for 100 ns;
    assert Y = "11111111";

    -- Enable
    G1 <= '1';
    wait for 30 ns;
    assert Y = "11111111";
    wait for 1 ns;
    assert Y = "11111110";

    -- Step through all outputs
    previous := "11111110";
    for k in 1 to 7 loop
      expected := "11111111";
      expected(k) := '0';

      ABC <= to_unsigned(k, 3);
      wait for 35 ns;
      assert Y = previous;
      wait for 1 ns;
      assert Y = expected;

      previous := expected;
    end loop;

    -- Check all combinations of enable and select inputs
    for g in 0 to 7 loop
      enables := std_ulogic_vector(to_unsigned(g, 3));
      G1 <= enables(2);
      G2A <= enables(1);
      G2B <= enables(0);

      for k in 0 to 7 loop
        expected := "11111111";
        if enables = "100" then
          expected(k) := '0';
        end if;

        ABC <= to_unsigned(k, 3);
        wait for 36 ns;
        assert Y = expected;
      end loop;
    end loop;

    -- Disabling takes effect even if the select inputs have just changed
    G1 <= '1';
    G2A <= '0';
    G2B <= '0';
    ABC <= "010";
    wait for 100 ns;
    assert Y = "11111011";
    ABC <= "011";
    wait for 1 ns;
    G2A <= '1';
    wait for 31 ns;
    assert Y = "11111111";
    wait for 100 ns;
    assert Y = "11111111";

    --
    report "SN74HC138 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
