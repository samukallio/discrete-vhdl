library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC4066 Test Bench ------------------------------------------------------

entity sn74hc4066_test is
end entity sn74hc4066_test;

architecture behavior of sn74hc4066_test is
  signal C : std_ulogic_vector(4 downto 1);
  signal A, B : std_logic_vector(4 downto 1);

  -- Two switches in series, from X1 through X2 to X3
  signal X_C : std_ulogic;
  signal X1, X2, X3 : std_logic;
  signal unused : std_logic_vector(4 downto 1);

  -- Counts the edges that a clock input would see on B(1)
  signal rising_edges, falling_edges : natural := 0;
  signal count_edges : boolean := false;
begin
  dut: entity work.SN74HC4066(behavioral)
    port map (
      C => C,
      A => A,
      B => B);

  series: entity work.SN74HC4066(behavioral)
    port map (
      C => (1 | 2 => X_C, others => '0'),
      A(1) => X1,
      A(2) => X2,
      A(3) => unused(1),
      A(4) => unused(2),
      B(1) => X2,
      B(2) => X3,
      B(3) => unused(3),
      B(4) => unused(4));

  process ( B(1) )
  begin
    if count_edges and rising_edge(B(1)) then
      rising_edges <= rising_edges + 1;
    elsif count_edges and falling_edge(B(1)) then
      falling_edges <= falling_edges + 1;
    end if;
  end process;

  process
  begin
    -- Initialize: all switches off
    C <= "0000";
    A <= "0101";
    B <= "ZZZZ";
    X_C <= '1';
    X1 <= 'Z';
    X3 <= 'Z';
    wait for 100 ns;
    assert B = "ZZZZ";

    -- Turn on, from A to B
    C <= "1111";
    wait for 35 ns;
    assert B = "ZZZZ";
    wait for 1 ns;
    assert B = "0101";
    assert A = "0101";
    A <= "1010";
    wait for 11 ns;
    assert B = "0101";
    wait for 1 ns;
    assert B = "1010";

    -- Turn off
    C <= "0000";
    wait for 39 ns;
    assert B = "1010";
    wait for 1 ns;
    assert B = "ZZZZ";
    assert A = "1010";

    -- Each switch has its own control
    for i in 1 to 4 loop
      C <= (others => '0');
      C(i) <= '1';
      wait for 40 ns;
      for j in 1 to 4 loop
        if i = j then
          assert B(j) = A(j);
        else
          assert B(j) = 'Z';
        end if;
      end loop;
    end loop;

    -- From B to A
    C <= "0000";
    A <= "ZZZZ";
    B <= "0011";
    wait for 100 ns;
    C <= "1111";
    wait for 35 ns;
    assert A = "ZZZZ";
    wait for 1 ns;
    assert A = "0011";
    B <= "1100";
    wait for 12 ns;
    assert A = "1100";

    -- Releasing the driven side releases the other one
    B <= "ZZZZ";
    wait for 12 ns;
    assert A = "ZZZZ";
    assert B = "ZZZZ";

    -- Reverse the direction while on, first with a gap and then without
    A <= "0110";
    wait for 12 ns;
    assert B = "0110";
    A <= "ZZZZ";
    B <= "1001";
    wait for 12 ns;
    assert A = "1001";
    assert B = "1001";
    A <= "0110";
    B <= "ZZZZ";
    wait for 12 ns;
    assert A = "0110";
    assert B = "0110";

    -- Pull-ups on side A, with open-drain outputs on both sides
    A <= "HHHH";
    wait for 12 ns;
    assert B = "HHHH";
    B <= "0ZZZ";
    wait for 12 ns;
    assert A = "0HHH";
    B <= "ZZZZ";
    wait for 12 ns;
    assert A = "HHHH";
    assert B = "HHHH";
    A <= "H0HH";
    wait for 12 ns;
    assert B = "H0HH";
    A <= "HHHH";
    wait for 12 ns;
    assert B = "HHHH";

    -- Two different levels stay on their own side when the switch turns on
    C <= "0000";
    A <= "0000";
    B <= "1111";
    wait for 100 ns;
    C <= "1111";
    wait for 100 ns;
    assert A = "0000";
    assert B = "1111";
    B <= "ZZZZ";
    wait for 12 ns;
    assert B = "0000";

    -- Switches in series
    X1 <= '1';
    wait for 23 ns;
    assert X2 = '1' and X3 = 'Z';
    wait for 1 ns;
    assert X3 = '1';
    X1 <= 'Z';
    X3 <= '0';
    wait for 24 ns;
    assert X1 = '0' and X2 = '0' and X3 = '0';
    X3 <= 'Z';
    wait for 24 ns;
    assert X1 = 'Z' and X2 = 'Z' and X3 = 'Z';

    -- Passing a clock through the switch
    A(1) <= '0';
    wait for 100 ns;
    count_edges <= true;
    for i in 1 to 10 loop
      A(1) <= '1';
      wait for 20 ns;
      A(1) <= '0';
      wait for 20 ns;
    end loop;
    assert rising_edges = 10 and falling_edges = 10;

    --
    report "SN74HC4066 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
