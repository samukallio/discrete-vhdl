library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC590A Test Bench ------------------------------------------------------

entity sn74hc590a_test is
end entity sn74hc590a_test;

architecture behavior of sn74hc590a_test is
  signal CCLK, CCKEN, CCLR, RCLK, OE, RCO : std_ulogic;
  signal Q : std_logic_vector(7 downto 0);

  -- Counter with both of its clocks connected to CCLK
  signal Q_tied : std_logic_vector(7 downto 0);
begin
  dut: entity work.SN74HC590A(behavioral)
    port map (
      CCLK => CCLK,
      CCKEN => CCKEN,
      CCLR => CCLR,
      RCLK => RCLK,
      OE => OE,
      RCO => RCO,
      Q => Q);

  tied: entity work.SN74HC590A(behavioral)
    port map (
      CCLK => CCLK,
      CCKEN => CCKEN,
      CCLR => CCLR,
      RCLK => CCLK,
      OE => '0',
      Q => Q_tied);

  process
  begin
    -- Initialize
    CCLK <= '0';
    CCKEN <= '0';
    CCLR <= '0';
    RCLK <= '0';
    OE <= '1';
    wait for 100 ns;
    assert Q = "ZZZZZZZZ" and RCO = '1';
    CCLR <= '1';
    wait for 50 ns;

    -- Store the cleared counter
    RCLK <= '1';
    wait for 50 ns;
    RCLK <= '0';
    OE <= '0';
    wait for 24 ns;
    assert Q = "ZZZZZZZZ";
    wait for 1 ns;
    assert Q = X"00";

    -- Count past the maximum, storing each count
    for i in 1 to 257 loop
      CCLK <= '1';
      wait for 29 ns;
      assert (RCO = '0') = (i = 256);
      wait for 1 ns;
      assert (RCO = '0') = (i = 255);
      RCLK <= '1';
      wait for 27 ns;
      assert to_integer(unsigned(Q)) = (i - 1) mod 256;
      wait for 1 ns;
      assert to_integer(unsigned(Q)) = i mod 256;
      CCLK <= '0';
      RCLK <= '0';
      wait for 30 ns;

      -- The register is one behind if it uses the same clock
      assert to_integer(unsigned(Q_tied)) = (i - 1) mod 256;
    end loop;

    -- The outputs only change on the register clock
    CCLK <= '1';
    wait for 100 ns;
    assert Q = X"01";
    CCLK <= '0';

    -- Counting is disabled while CCKEN = 1
    CCKEN <= '1';
    wait for 50 ns;
    CCLK <= '1';
    wait for 50 ns;
    CCKEN <= '0';
    wait for 50 ns;
    RCLK <= '1';
    wait for 50 ns;
    assert Q = X"02";
    CCLK <= '0';
    RCLK <= '0';

    -- Disable the outputs
    OE <= '1';
    wait for 24 ns;
    assert Q = X"02";
    wait for 1 ns;
    assert Q = "ZZZZZZZZ";
    OE <= '0';
    wait for 50 ns;
    assert Q = X"02";

    -- Clearing the counter resets RCO, but not the register
    for i in 3 to 255 loop
      CCLK <= '1';
      wait for 30 ns;
      CCLK <= '0';
      wait for 30 ns;
    end loop;
    assert RCO = '0';
    CCLR <= '0';
    wait for 25 ns;
    assert RCO = '0';
    wait for 1 ns;
    assert RCO = '1';
    assert Q = X"02";
    CCLK <= '1';
    wait for 50 ns;
    RCLK <= '1';
    wait for 50 ns;
    assert Q = X"00";

    --
    report "SN74HC590A tests complete" severity note;
    wait;
  end process;
end architecture behavior;
