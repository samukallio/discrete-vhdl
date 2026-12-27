library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC02 Test Bench --------------------------------------------------------

entity sn74hc02_test is
end entity sn74hc02_test;

architecture behavior of sn74hc02_test is
  signal A, B, Y : std_ulogic_vector(4 downto 1);

  -- Output for each combination of inputs, A being the least significant bit
  constant truth_table : std_ulogic_vector(0 to 3) := "1000";
begin
  dut: entity work.SN74HC02(behavioral)
    port map (
      A => A,
      B => B,
      Y => Y);

  process
    variable inputs : unsigned(1 downto 0);
    variable expected, previous : std_ulogic_vector(4 downto 1);
  begin
    wait for 100 ns;

    -- Apply all input combinations to all gates. Each gate is at a different
    -- point of the sequence, to check that they are independent.
    for k in 0 to 8 loop
      for i in 1 to 4 loop
        inputs := to_unsigned((k + (i - 1) * (k / 4 + 1)) mod 4, 2);
        A(i) <= inputs(0);
        B(i) <= inputs(1);
        expected(i) := truth_table(to_integer(inputs));
      end loop;

      -- Check the outputs and the propagation delay
      wait for 17 ns;
      assert k = 0 or Y = previous;
      wait for 1 ns;
      assert Y = expected
        report "Y = " & to_string(Y) & ", expected " & to_string(expected)
        severity error;

      previous := expected;
    end loop;

    --
    report "SN74HC02 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
