library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC148 Test Bench -------------------------------------------------------

entity sn74hc148_test is
end entity sn74hc148_test;

architecture behavior of sn74hc148_test is
  signal EI : std_ulogic;
  signal D : std_ulogic_vector(7 downto 0);
  signal A : std_ulogic_vector(2 downto 0);
  signal GS, EO : std_ulogic;
begin
  dut: entity work.SN74HC148(behavioral)
    port map (
      EI => EI,
      D => D,
      A => A,
      GS => GS,
      EO => EO);

  process
    type code_table is array(0 to 7) of std_ulogic_vector(2 downto 0);
    constant codes : code_table :=
      ("111", "110", "101", "100", "011", "010", "001", "000");
    variable highest : integer;
  begin
    -- Initialize: disabled
    EI <= '1';
    D <= "00000000";
    wait for 100 ns;
    assert A = "111" and GS = '1' and EO = '1';

    -- Enable with no active inputs
    D <= "11111111";
    wait for 100 ns;
    EI <= '0';
    wait for 32 ns;
    assert EO = '1';
    wait for 1 ns;
    assert EO = '0';
    wait for 100 ns;
    assert A = "111" and GS = '1' and EO = '0';

    -- Delays from D
    D(6) <= '0';
    wait for 29 ns;
    assert EO = '0';
    wait for 1 ns;
    assert EO = '1';
    wait for 5 ns;
    assert A = "111";
    wait for 1 ns;
    assert A = "001";
    wait for 1 ns;
    assert GS = '1';
    wait for 1 ns;
    assert GS = '0';

    -- Delays from EI
    EI <= '1';
    wait for 28 ns;
    assert GS = '0';
    wait for 1 ns;
    assert GS = '1';
    wait for 9 ns;
    assert A = "001";
    wait for 1 ns;
    assert A = "111";
    assert EO = '1';

    -- Check all input combinations
    EI <= '0';
    for k in 0 to 255 loop
      D <= std_ulogic_vector(to_unsigned(k, 8));
      wait for 39 ns;

      highest := -1;
      for i in 0 to 7 loop
        if D(i) = '0' then
          highest := i;
        end if;
      end loop;

      if highest >= 0 then
        assert A = codes(highest) and GS = '0' and EO = '1';
      else
        assert A = "111" and GS = '1' and EO = '0';
      end if;
    end loop;

    --
    report "SN74HC148 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
