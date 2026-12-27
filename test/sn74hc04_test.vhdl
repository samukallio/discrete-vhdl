library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC04 Test Bench --------------------------------------------------------

entity sn74hc04_test is
end entity sn74hc04_test;

architecture behavior of sn74hc04_test is
  signal A, Y : std_ulogic_vector(6 downto 1);

  -- Output for each combination of inputs, A being the least significant bit
  constant truth_table : std_ulogic_vector(0 to 1) := "10";
begin
  dut: entity work.SN74HC04(behavioral)
    port map (
      A => A,
      Y => Y);

  process
    variable inputs : unsigned(0 downto 0);
    variable expected, previous : std_ulogic_vector(6 downto 1);
  begin
    wait for 100 ns;

    -- Apply all input combinations to all gates. Each gate is at a different
    -- point of the sequence, to check that they are independent.
    for k in 0 to 4 loop
      for i in 1 to 6 loop
        inputs := to_unsigned((k + (i - 1) * (k / 2 + 1)) mod 2, 1);
        A(i) <= inputs(0);
        expected(i) := truth_table(to_integer(inputs));
      end loop;

      -- Check the outputs and the propagation delay
      wait for 18 ns;
      assert k = 0 or Y = previous;
      wait for 1 ns;
      assert Y = expected
        report "Y = " & to_string(Y) & ", expected " & to_string(expected)
        severity error;

      previous := expected;
    end loop;

    --
    report "SN74HC04 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
