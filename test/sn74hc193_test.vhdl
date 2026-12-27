library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC193 Test Bench -------------------------------------------------------

entity sn74hc193_test is
end entity sn74hc193_test;

architecture behavior of sn74hc193_test is
  signal UP, DOWN, CLR, LOAD : std_ulogic;
  signal D, Q : std_ulogic_vector(3 downto 0);
  signal CO, BO : std_ulogic;

  -- Second stage of a cascaded 8-bit counter
  signal Q_high : std_ulogic_vector(3 downto 0);
begin
  dut: entity work.SN74HC193(behavioral)
    port map (
      UP => UP,
      DOWN => DOWN,
      CLR => CLR,
      LOAD => LOAD,
      D => D,
      Q => Q,
      CO => CO,
      BO => BO);

  second_stage: entity work.SN74HC193(behavioral)
    port map (
      UP => CO,
      DOWN => BO,
      CLR => CLR,
      LOAD => '1',
      D => "0000",
      Q => Q_high);

  process
    -- Pulse a count input low, and check the outputs along the way
    procedure pulse (
      signal clock : out std_ulogic;
      before, after_edge : natural range 0 to 15;
      expected_CO, expected_BO : std_ulogic) is
    begin
      clock <= '0';
      wait for 32 ns;
      assert CO = '1' and BO = '1';
      wait for 1 ns;
      assert CO = expected_CO and BO = expected_BO;
      wait for 17 ns;
      clock <= '1';
      wait for 32 ns;
      assert CO = expected_CO and BO = expected_BO;
      wait for 1 ns;
      assert CO = '1' and BO = '1';
      wait for 16 ns;
      assert to_integer(unsigned(Q)) = before;
      wait for 1 ns;
      assert to_integer(unsigned(Q)) = after_edge;
    end procedure;

    variable expected_carry : std_ulogic;
  begin
    -- Initialize
    UP <= '1';
    DOWN <= '1';
    CLR <= '1';
    LOAD <= '1';
    D <= "0000";
    wait for 100 ns;
    assert Q = "0000" and CO = '1' and BO = '1';
    CLR <= '0';
    wait for 50 ns;

    -- Count up through the whole range, and past it
    for i in 0 to 16 loop
      expected_carry := '0' when i = 15 else '1';
      pulse(UP, i mod 16, (i + 1) mod 16, expected_carry, '1');
    end loop;

    -- Count down through the whole range
    for i in 17 downto 1 loop
      expected_carry := '0' when i = 16 else '1';
      pulse(DOWN, i mod 16, (i - 1) mod 16, '1', expected_carry);
    end loop;

    -- Asynchronous load
    D <= "1010";
    wait for 50 ns;
    assert Q = "0000";
    LOAD <= '0';
    wait for 51 ns;
    assert Q = "0000";
    wait for 1 ns;
    assert Q = "1010";

    -- The outputs follow D while loading, and the count inputs are ignored
    D <= "0101";
    wait for 52 ns;
    assert Q = "0101";
    UP <= '0';
    wait for 50 ns;
    UP <= '1';
    wait for 100 ns;
    assert Q = "0101";
    LOAD <= '1';
    wait for 50 ns;
    D <= "1111";
    wait for 100 ns;
    assert Q = "0101";
    pulse(UP, 5, 6, '1', '1');

    -- Asynchronous clear overrides load
    CLR <= '1';
    wait for 47 ns;
    assert Q = "0110";
    wait for 1 ns;
    assert Q = "0000";
    LOAD <= '0';
    wait for 100 ns;
    assert Q = "0000";
    LOAD <= '1';
    wait for 50 ns;
    CLR <= '0';
    wait for 100 ns;

    -- Count up and down on the cascaded counter
    for i in 1 to 40 loop
      UP <= '0';
      wait for 50 ns;
      UP <= '1';
      wait for 100 ns;
      assert to_integer(unsigned(Q_high & Q)) = i;
    end loop;
    for i in 39 downto 0 loop
      DOWN <= '0';
      wait for 50 ns;
      DOWN <= '1';
      wait for 100 ns;
      assert to_integer(unsigned(Q_high & Q)) = i;
    end loop;

    --
    report "SN74HC193 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
