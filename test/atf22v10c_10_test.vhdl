library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ATF22V10C-10 Test Bench ----------------------------------------------------
--
-- Checks the timing of the -10 speed grade. The logic itself is tested by
-- atf22v10c_test, which also describes the pins of atf22v10c_test.jed.

entity atf22v10c_10_test is
  generic (
    constant JED_FILE: string := "test/atf22v10c_test.jed");
end entity atf22v10c_10_test;

architecture behavior of atf22v10c_10_test is
  signal CLK, D, RST, SET, OE, A, B : std_ulogic;
  signal P : std_ulogic_vector(4 downto 0);
  signal IO : std_logic_vector(23 downto 14);
begin
  dut: entity work.ATF22V10C_10(behavioral)
    generic map (
      JED_FILE => JED_FILE)
    port map (
      CLK => CLK,
      I(2) => D,
      I(3) => RST,
      I(4) => SET,
      I(5) => OE,
      I(6) => A,
      I(7) => B,
      I(11 downto 8) => P(3 downto 0),
      I13 => P(4),
      IO => IO);

  process
  begin
    CLK <= '0';
    D <= '0';
    RST <= '0';
    SET <= '0';
    OE <= '1';
    A <= '0';
    B <= '1';
    P <= "00000";
    IO <= (others => 'Z');
    IO(19) <= '0';
    wait for 100 ns;
    assert IO(23) = '0';
    assert IO(21) = '0';
    assert IO(16) = '1';

    -- Input to combinatorial output (t_PD)
    A <= '1';
    wait for 9.9 ns;
    assert IO(21) = '0';
    assert IO(20) = '1';
    wait for 0.1 ns;
    assert IO(21) = '1';
    assert IO(20) = '0';
    wait for 50 ns;

    -- Clock to registered output (t_CO), with the minimum setup time (t_S)
    D <= '1';
    wait for 4.5 ns;
    CLK <= '1';
    wait for 3 ns;    -- minimum clock width (t_W)
    CLK <= '0';
    wait for 3.4 ns;
    assert IO(23) = '0';
    assert IO(17) = '0';
    wait for 0.1 ns;
    assert IO(23) = '1';
    assert IO(17) = '1';

    -- Register feedback to combinatorial output (t_CF + t_PD)
    wait for 5.9 ns;
    assert IO(16) = '1';
    wait for 0.1 ns;
    assert IO(16) = '0';
    wait for 50 ns;

    -- Output disable (t_ER) and enable (t_EA)
    OE <= '0';
    wait for 8.9 ns;
    assert IO(23) = '1';
    wait for 0.1 ns;
    assert IO(23) = 'Z';
    wait for 50 ns;
    OE <= '1';
    wait for 9.9 ns;
    assert IO(23) = 'Z';
    wait for 0.1 ns;
    assert IO(23) = '1';
    wait for 50 ns;

    -- Asynchronous reset (t_AP), with the minimum width (t_AW)
    RST <= '1';
    wait for 8 ns;
    RST <= '0';
    wait for 3.9 ns;
    assert IO(23) = '1';
    assert IO(17) = '1';
    wait for 0.1 ns;
    assert IO(23) = '0';
    assert IO(17) = '0';
    wait for 50 ns;

    -- Clock at the minimum recovery time after a reset (t_AR)
    RST <= '1';
    wait for 20 ns;
    RST <= '0';
    wait for 6 ns;
    CLK <= '1';
    wait for 6.5 ns;
    assert IO(23) = '1';
    assert IO(17) = '1';
    CLK <= '0';
    D <= '0';
    wait for 50 ns;

    -- Synchronous preset with the minimum setup time (t_SP)
    SET <= '1';
    wait for 6 ns;
    CLK <= '1';
    wait for 20 ns;
    assert IO(23) = '1';
    assert IO(17) = '1';
    CLK <= '0';
    wait for 20 ns;

    -- Clock at the minimum recovery time after a preset (t_SPR)
    SET <= '0';
    wait for 8 ns;
    CLK <= '1';
    wait for 6.4 ns;
    assert IO(23) = '1';
    wait for 0.1 ns;
    assert IO(23) = '0';
    assert IO(17) = '0';

    --
    report "ATF22V10C-10 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
