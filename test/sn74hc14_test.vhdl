library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC14 Test Bench --------------------------------------------------------

entity sn74hc14_test is
end entity sn74hc14_test;

architecture behavior of sn74hc14_test is
  signal A, Y : std_ulogic_vector(6 downto 1);
begin
  dut: entity work.SN74HC14(behavioral)
    port map (
      A => A,
      Y => Y);

  process
  begin
    -- Initialize
    A <= "000000";
    wait for 100 ns;
    assert Y = "111111";

    -- Toggle all gates, checking the propagation delay
    A <= "111111";
    wait for 24 ns;
    assert Y = "111111";
    wait for 1 ns;
    assert Y = "000000";

    -- Check that each input only affects its own output
    for i in 1 to 6 loop
      A <= (others => '0');
      A(i) <= '1';
      wait for 25 ns;
      for j in 1 to 6 loop
        if i = j then
          assert Y(j) = '0';
        else
          assert Y(j) = '1';
        end if;
      end loop;
    end loop;

    --
    report "SN74HC14 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
