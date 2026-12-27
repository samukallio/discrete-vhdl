library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC377 Test Bench -------------------------------------------------------

entity sn74hc377_test is
end entity sn74hc377_test;

architecture behavior of sn74hc377_test is
  signal CLK, CLKEN : std_ulogic;
  signal D, Q : std_ulogic_vector(7 downto 0);
begin
  dut: entity work.SN74HC377(behavioral)
    port map (
      CLK => CLK,
      CLKEN => CLKEN,
      D => D,
      Q => Q);

  process
    variable previous : std_ulogic_vector(7 downto 0);
  begin
    -- Initialize
    CLK <= '0';
    CLKEN <= '0';
    D <= X"A5";
    wait for 100 ns;

    -- Nothing is stored before the first clock edge
    assert Q = "UUUUUUUU";
    CLK <= '1';
    wait for 32 ns;
    assert Q = X"A5";
    CLK <= '0';

    -- Each bit is stored in its own flip-flop, on the rising edge only
    for i in 0 to 7 loop
      previous := Q;
      D <= (others => '0');
      D(i) <= '1';
      wait for 50 ns;
      assert Q = previous;
      CLK <= '1';
      wait for 31 ns;
      assert Q = previous;
      wait for 1 ns;
      assert to_integer(unsigned(Q)) = 2**i;

      -- D is ignored after the clock edge
      D <= X"FF";
      wait for 50 ns;
      CLK <= '0';
      wait for 50 ns;
      assert to_integer(unsigned(Q)) = 2**i;
    end loop;

    -- Clock edges are ignored while CLKEN = 1, and D may then change freely
    CLKEN <= '1';
    D <= X"3C";
    wait for 50 ns;
    CLK <= '1';
    wait for 1 ns;
    D <= X"C3";
    wait for 50 ns;
    assert Q = X"80";

    -- Enabling doesn't cause a clock edge, whether CLK is high or low
    CLKEN <= '0';
    wait for 50 ns;
    assert Q = X"80";
    CLKEN <= '1';
    CLK <= '0';
    wait for 50 ns;
    CLKEN <= '0';
    wait for 50 ns;
    assert Q = X"80";

    -- The next clock edge stores data again
    CLK <= '1';
    wait for 32 ns;
    assert Q = X"C3";

    --
    report "SN74HC377 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
