library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC166 Test Bench -------------------------------------------------------

entity sn74hc166_test is
end entity sn74hc166_test;

architecture behavior of sn74hc166_test is
  signal CLK, CLK_INH : std_ulogic;
  signal CLR : std_ulogic;
  signal SH_LD : std_ulogic;
  signal SER : std_ulogic;
  signal D : std_ulogic_vector(7 downto 0);
  signal QH : std_ulogic;
begin
  dut: entity work.SN74HC166(behavioral)
    port map (
      CLK => CLK,
      CLK_INH => CLK_INH,
      CLR => CLR,
      SH_LD => SH_LD,
      SER => SER,
      D => D,
      QH => QH);

  process
    constant parallel_data : std_ulogic_vector(7 downto 0) := "10110010";
    constant serial_data : std_ulogic_vector(7 downto 0) := "01101001";
  begin
    -- Initialize
    CLK <= '0';
    CLK_INH <= '0';
    CLR <= '0';
    SH_LD <= '0';
    SER <= '0';
    D <= parallel_data;
    wait for 100 ns;
    assert QH = '0';
    CLR <= '1';

    -- Loading is synchronous
    wait for 100 ns;
    assert QH = '0';
    CLK <= '1';
    wait for 29 ns;
    assert QH = '0';
    wait for 1 ns;
    assert QH = parallel_data(7);
    CLK <= '0';
    SH_LD <= '1';

    -- Shift out the parallel data while shifting in the serial data
    for i in 7 downto 0 loop
      SER <= serial_data(i);
      wait for 30 ns;
      CLK <= '1';
      wait for 30 ns;
      if i > 0 then
        assert QH = parallel_data(i - 1);
      else
        assert QH = serial_data(7);
      end if;
      CLK <= '0';
    end loop;

    -- Shift out the rest of the serial data
    SER <= '0';
    for i in 6 downto 0 loop
      wait for 30 ns;
      CLK <= '1';
      wait for 30 ns;
      assert QH = serial_data(i);
      CLK <= '0';
    end loop;

    -- Load again
    D <= "10100000";
    SH_LD <= '0';
    wait for 30 ns;
    CLK <= '1';
    wait for 30 ns;
    assert QH = '1';

    -- Check CLK_INH = 1 inhibits CLK
    CLK_INH <= '1';
    SH_LD <= '1';
    wait for 30 ns;
    CLK <= '0';
    wait for 30 ns;
    CLK <= '1';
    wait for 100 ns;
    assert QH = '1';

    -- Check that shifting resumes when CLK_INH = 0
    CLK_INH <= '0';
    wait for 30 ns;
    assert QH = '1';
    CLK <= '0';
    wait for 30 ns;
    CLK <= '1';
    wait for 30 ns;
    assert QH = '0';
    CLK <= '0';

    -- CLK_INH acts as a clock while CLK is low
    wait for 30 ns;
    CLK_INH <= '1';
    wait for 30 ns;
    assert QH = '1';
    CLK_INH <= '0';
    wait for 30 ns;

    -- Clear is asynchronous
    CLR <= '0';
    wait for 23 ns;
    assert QH = '1';
    wait for 1 ns;
    assert QH = '0';

    -- Clear overrides load
    D <= "11111111";
    SH_LD <= '0';
    wait for 30 ns;
    CLK <= '1';
    wait for 100 ns;
    assert QH = '0';

    --
    report "SN74HC166 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
