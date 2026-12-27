library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC21 Test Bench --------------------------------------------------------

entity sn74hc21_test is
end entity sn74hc21_test;

architecture behavior of sn74hc21_test is
  signal A, B, C, D, Y : std_ulogic_vector(2 downto 1);

  -- Output for each combination of inputs, A being the least significant bit
  constant truth_table : std_ulogic_vector(0 to 15) := "0000000000000001";
begin
  dut: entity work.SN74HC21(behavioral)
    port map (
      A => A,
      B => B,
      C => C,
      D => D,
      Y => Y);

  process
    variable inputs : unsigned(3 downto 0);
    variable expected, previous : std_ulogic_vector(2 downto 1);
  begin
    wait for 100 ns;

    -- Apply all input combinations to all gates. Each gate is at a different
    -- point of the sequence, to check that they are independent.
    for k in 0 to 32 loop
      for i in 1 to 2 loop
        inputs := to_unsigned((k + (i - 1) * (k / 16 + 1)) mod 16, 4);
        A(i) <= inputs(0);
        B(i) <= inputs(1);
        C(i) <= inputs(2);
        D(i) <= inputs(3);
        expected(i) := truth_table(to_integer(inputs));
      end loop;

      -- Check the outputs and the propagation delay
      wait for 21 ns;
      assert k = 0 or Y = previous;
      wait for 1 ns;
      assert Y = expected
        report "Y = " & to_string(Y) & ", expected " & to_string(expected)
        severity error;

      previous := expected;
    end loop;

    --
    report "SN74HC21 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
