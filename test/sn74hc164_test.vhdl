library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC164 Test Bench -------------------------------------------------------

entity sn74hc164_test is
end entity sn74hc164_test;

architecture behavior of sn74hc164_test is
  signal CLK, CLR, A, B : std_ulogic;
  signal Q : std_ulogic_vector(7 downto 0);
begin
  dut: entity work.SN74HC164(behavioral)
    port map (
      CLK => CLK,
      CLR => CLR,
      A => A,
      B => B,
      Q => Q);

  process
    constant serial_data : std_ulogic_vector(0 to 15) := "1011001110001011";
    variable expected : std_ulogic_vector(7 downto 0);
  begin
    -- Initialize
    CLK <= '0';
    CLR <= '0';
    A <= '1';
    B <= '1';
    wait for 100 ns;
    assert Q = "00000000";

    -- Clear overrides the clock
    CLK <= '1';
    wait for 50 ns;
    assert Q = "00000000";
    CLK <= '0';
    CLR <= '1';
    wait for 50 ns;
    assert Q = "00000000";

    -- The input is A and B
    CLK <= '1';
    wait for 34 ns;
    assert Q = "00000000";
    wait for 1 ns;
    assert Q = "00000001";
    CLK <= '0';
    A <= '0';
    wait for 35 ns;
    CLK <= '1';
    wait for 35 ns;
    assert Q = "00000010";
    CLK <= '0';
    A <= '1';
    B <= '0';
    wait for 35 ns;
    CLK <= '1';
    wait for 35 ns;
    assert Q = "00000100";
    CLK <= '0';
    A <= '0';
    wait for 35 ns;
    CLK <= '1';
    wait for 35 ns;
    assert Q = "00001000";

    -- While one input is low, the other may change at any time
    CLK <= '0';
    wait for 30 ns;
    A <= '1';
    wait for 5 ns;
    CLK <= '1';
    wait for 1 ns;
    A <= '0';
    wait for 34 ns;
    assert Q = "00010000";
    CLK <= '0';

    -- Asynchronous clear
    CLR <= '0';
    wait for 40 ns;
    assert Q = "00010000";
    wait for 1 ns;
    assert Q = "00000000";
    CLR <= '1';

    -- Shift in a longer sequence
    A <= '1';
    expected := "00000000";
    for i in serial_data'range loop
      B <= serial_data(i);
      wait for 20 ns;
      CLK <= '1';
      wait for 35 ns;
      expected := expected(6 downto 0) & serial_data(i);
      assert Q = expected;
      CLK <= '0';
    end loop;

    --
    report "SN74HC164 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
