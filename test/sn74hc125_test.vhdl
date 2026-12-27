library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC125 Test Bench -------------------------------------------------------

entity sn74hc125_test is
end entity sn74hc125_test;

architecture behavior of sn74hc125_test is
  signal OE, A : std_ulogic_vector(4 downto 1);
  signal Y : std_logic_vector(4 downto 1);
begin
  dut: entity work.SN74HC125(behavioral)
    port map (
      OE => OE,
      A => A,
      Y => Y);

  process
  begin
    -- Initialize: all outputs disabled
    OE <= "1111";
    A <= "0000";
    wait for 100 ns;
    assert Y = "ZZZZ";

    -- Inputs have no effect on disabled outputs
    A <= "0101";
    wait for 100 ns;
    assert Y = "ZZZZ";

    -- Enable
    OE <= "0000";
    wait for 23 ns;
    assert Y = "ZZZZ";
    wait for 1 ns;
    assert Y = "0101";

    -- Propagation delay
    A <= "1010";
    wait for 23 ns;
    assert Y = "0101";
    wait for 1 ns;
    assert Y = "1010";

    -- Disable
    OE <= "1111";
    wait for 23 ns;
    assert Y = "1010";
    wait for 1 ns;
    assert Y = "ZZZZ";

    -- Each buffer has its own enable
    for i in 1 to 4 loop
      OE <= "1111";
      OE(i) <= '0';
      wait for 24 ns;
      for j in 1 to 4 loop
        if i = j then
          assert Y(j) = A(j);
        else
          assert Y(j) = 'Z';
        end if;
      end loop;
    end loop;

    --
    report "SN74HC125 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
