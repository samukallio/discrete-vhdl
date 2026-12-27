library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC4040 Test Bench ------------------------------------------------------

entity sn74hc4040_test is
end entity sn74hc4040_test;

architecture behavior of sn74hc4040_test is
  signal CLK : std_ulogic;
  signal CLR : std_ulogic;
  signal Q : std_ulogic_vector(11 downto 0);
begin
  dut: entity work.SN74HC4040(behavioral)
    port map (
      CLK => CLK,
      CLR => CLR,
      Q => Q);

  process
  begin
    -- Initialize
    CLK <= '0';
    CLR <= '1';
    wait for 100 ns;
    assert Q = X"000";
    CLR <= '0';
    wait for 12 ns;

    -- Nothing happens on the rising edge
    CLK <= '1';
    wait for 100 ns;
    assert Q = X"000";

    -- Count on the falling edge
    CLK <= '0';
    wait for 29 ns;
    assert Q = X"000";
    wait for 1 ns;
    assert Q = X"001";

    -- Going from 1 to 2, QB changes one stage delay after QA
    CLK <= '1';
    wait for 18 ns;
    CLK <= '0';
    wait for 30 ns;
    assert Q = X"000";
    wait for 14 ns;
    assert Q = X"000";
    wait for 1 ns;
    assert Q = X"002";

    -- Count up to 4095, letting all stages settle (30 ns + 11 * 15 ns)
    for k in 3 to 4095 loop
      CLK <= '1';
      wait for 18 ns;
      CLK <= '0';
      wait for 195 ns;
      assert Q = std_ulogic_vector(to_unsigned(k, 12));
    end loop;

    -- Wrap around from 4095 to 0, which ripples through all stages
    CLK <= '1';
    wait for 18 ns;
    CLK <= '0';
    wait for 194 ns;
    assert Q = X"800";
    wait for 1 ns;
    assert Q = X"000";

    -- Count at full speed, without waiting for the stages to settle
    for k in 1 to 1000 loop
      CLK <= '1';
      wait for 18 ns;
      CLK <= '0';
      wait for 18 ns;
    end loop;
    wait for 177 ns;
    assert Q = std_ulogic_vector(to_unsigned(1000, 12));

    -- Clear is asynchronous
    CLR <= '1';
    wait for 27 ns;
    assert Q = std_ulogic_vector(to_unsigned(1000, 12));
    wait for 1 ns;
    assert Q = X"000";

    -- Clear overrides the clock
    CLK <= '1';
    wait for 18 ns;
    CLK <= '0';
    wait for 195 ns;
    assert Q = X"000";

    -- A short clear while a change is still rippling through
    CLR <= '0';
    wait for 12 ns;
    for k in 1 to 8 loop
      CLK <= '1';
      wait for 18 ns;
      CLK <= '0';
      wait for 18 ns;
    end loop;
    CLR <= '1';
    wait for 14 ns;
    CLR <= '0';
    wait for 300 ns;
    assert Q = X"000";

    --
    report "SN74HC4040 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
