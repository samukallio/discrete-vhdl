library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC163 Test Bench -------------------------------------------------------

entity sn74hc163_test is
end entity sn74hc163_test;

architecture behavior of sn74hc163_test is
  signal CLK : std_ulogic;
  signal CLR, LOAD : std_ulogic;
  signal ENP, ENT : std_ulogic;
  signal RCO1, RCO2 : std_ulogic;
  signal D : std_ulogic_vector(3 downto 0);
  signal Q1, Q2 : std_ulogic_vector(3 downto 0);
begin
  -- Two counters cascaded into an 8-bit counter
  dut1: entity work.SN74HC163(behavioral)
    port map (
      CLK => CLK,
      CLR => CLR,
      LOAD => LOAD,
      ENP => ENP,
      ENT => ENT,
      RCO => RCO1,
      D => D,
      Q => Q1);

  dut2: entity work.SN74HC163(behavioral)
    port map (
      CLK => CLK,
      CLR => CLR,
      LOAD => LOAD,
      ENP => ENP,
      ENT => RCO1,
      RCO => RCO2,
      D => D,
      Q => Q2);

  process
  begin
    -- Initialize
    CLK <= '0';
    CLR <= '1';
    LOAD <= '0';
    ENP <= '1';
    ENT <= '1';
    D <= "1100";
    wait for 100 ns;

    -- Load counters with 1100
    CLK <= '1';
    wait for 40 ns;
    assert Q1 = "0000";
    wait for 1 ns;
    assert Q1 = "1100";
    assert Q2 = "1100";
    CLK <= '0';

    -- Clear is synchronous: nothing happens until the next clock edge
    CLR <= '0';
    wait for 100 ns;
    assert Q1 = "1100";

    -- Clear overrides load
    CLK <= '1';
    wait for 40 ns;
    assert Q1 = "1100";
    wait for 1 ns;
    assert Q1 = "0000";
    assert Q2 = "0000";
    CLK <= '0';
    CLR <= '1';
    LOAD <= '1';
    wait for 50 ns;

    -- Count from 0 to 255 and wrap around
    for k in 1 to 256 loop
      CLK <= '1';

      -- Check count output
      wait for 41 ns;
      assert Q2 & Q1 = std_ulogic_vector(to_unsigned(k mod 256, 8));

      -- Check RCO = 1 iff Q = 1111
      wait for 2 ns;
      if k mod 16 = 15 then
        assert RCO1 = '1';
      else
        assert RCO1 = '0';
      end if;

      CLK <= '0';
      wait for 40 ns;
      if k = 255 then
        assert RCO2 = '1';
      else
        assert RCO2 = '0';
      end if;
    end loop;

    -- Load counters with 1111
    D <= "1111";
    LOAD <= '0';
    wait for 50 ns;
    CLK <= '1';
    wait for 43 ns;
    assert Q1 = "1111";
    assert RCO1 = '1';
    CLK <= '0';
    LOAD <= '1';

    -- Check ENP = 0 inhibits counting, but doesn't affect RCO
    ENP <= '0';
    wait for 50 ns;
    CLK <= '1';
    wait for 50 ns;
    assert Q1 = "1111";
    assert RCO1 = '1';
    CLK <= '0';

    -- Check ENT = 0 inhibits counting and implies RCO = 0
    ENP <= '1';
    ENT <= '0';
    wait for 38 ns;
    assert RCO1 = '1';
    wait for 1 ns;
    assert RCO1 = '0';
    wait for 50 ns;
    CLK <= '1';
    wait for 50 ns;
    assert Q1 = "1111";
    CLK <= '0';

    -- Check ENT = 1 implies RCO = 1 (when Q = 1111)
    ENT <= '1';
    wait for 39 ns;
    assert RCO1 = '1';

    --
    report "SN74HC163 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
