library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC165 Test Bench -------------------------------------------------------

entity sn74hc165_test is
end entity sn74hc165_test;

architecture behavior of sn74hc165_test is
  signal CLK, CLK_INH, SH_LD, SER : std_ulogic;
  signal D : std_ulogic_vector(7 downto 0);
  signal QH, notQH : std_ulogic;
begin
  dut: entity work.SN74HC165(behavioral)
    port map (
      CLK => CLK,
      CLK_INH => CLK_INH,
      SH_LD => SH_LD,
      SER => SER,
      D => D,
      QH => QH,
      notQH => notQH);

  process
    constant parallel_data : std_ulogic_vector(7 downto 0) := "10110010";
    constant serial_data : std_ulogic_vector(7 downto 0) := "01101001";
  begin
    -- Initialize: loading is asynchronous
    CLK <= '0';
    CLK_INH <= '0';
    SH_LD <= '0';
    SER <= '0';
    D <= "00000000";
    wait for 100 ns;
    assert QH = '0';

    -- The outputs follow D while loading
    D <= parallel_data;
    wait for 29 ns;
    assert QH = '0' and notQH = '1';
    wait for 1 ns;
    assert QH = '1' and notQH = '0';

    -- Loading overrides the clock
    CLK <= '1';
    wait for 100 ns;
    assert QH = '1';
    CLK <= '0';
    SH_LD <= '1';
    wait for 30 ns;

    -- D is ignored while not loading
    D <= "00000000";
    wait for 30 ns;
    assert QH = '1';

    -- Shift out the parallel data while shifting in the serial data
    for i in 7 downto 0 loop
      assert QH = parallel_data(i) and notQH = not parallel_data(i);
      SER <= serial_data(i);
      wait for 30 ns;
      CLK <= '1';
      wait for 29 ns;
      assert QH = parallel_data(i);
      wait for 1 ns;
      CLK <= '0';
    end loop;

    -- Shift out the serial data
    SER <= '0';
    for i in 7 downto 0 loop
      assert QH = serial_data(i) and notQH = not serial_data(i);
      wait for 30 ns;
      CLK <= '1';
      wait for 30 ns;
      CLK <= '0';
    end loop;

    -- Load again, checking the delay from SH_LD
    D <= "10100000";
    wait for 30 ns;
    SH_LD <= '0';
    wait for 29 ns;
    assert QH = '0';
    wait for 1 ns;
    assert QH = '1';
    SH_LD <= '1';
    wait for 30 ns;
    CLK <= '1';
    wait for 30 ns;
    assert QH = '0';

    -- Check that CLK_INH = 1 inhibits CLK
    CLK_INH <= '1';
    wait for 30 ns;
    CLK <= '0';
    wait for 30 ns;
    CLK <= '1';
    wait for 100 ns;
    assert QH = '0';

    -- Check that shifting resumes when CLK_INH = 0
    CLK_INH <= '0';
    wait for 30 ns;
    assert QH = '0';
    CLK <= '0';
    wait for 30 ns;
    CLK <= '1';
    wait for 30 ns;
    assert QH = '1';
    CLK <= '0';

    -- CLK_INH acts as a clock while CLK is low
    wait for 30 ns;
    CLK_INH <= '1';
    wait for 30 ns;
    assert QH = '0';

    --
    report "SN74HC165 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
