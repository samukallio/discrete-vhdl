library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- ATF22V10C Test Bench -------------------------------------------------------
--
-- Uses the logic in atf22v10c_test.jed, which must be found under JED_FILE.
-- Pins 2 to 7 are inputs:
--
--   D = 2, RST = 3, SET = 4, OE = 5, A = 6, B = 7
--
-- RST is the asynchronous reset, and SET is the synchronous preset. The macrocells
-- are (Q being the register, and "enabled" being the output enable):
--
--   23: Q := D, active high, enabled by OE
--   22: Q := D, active low
--   21: A and B, active high
--   20: A and B, active low, enabled by OE
--   19: never enabled, used as an input
--   18: pin 19
--   17: Q := not Q, active high
--   16: complement of the register of pin 17
--   15: pin 20
--   14: A xor B

entity atf22v10c_test is
  generic (
    constant JED_FILE: string := "test/atf22v10c_test.jed");
end entity atf22v10c_test;

architecture behavior of atf22v10c_test is
  signal CLK, D, RST, SET, OE, A, B : std_ulogic;
  signal IO : std_logic_vector(23 downto 14);
begin
  dut: entity work.ATF22V10C(behavioral)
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
      I(11 downto 8) => "0000",
      IO => IO);

  process
  begin
    -- Initialize
    CLK <= '0';
    D <= '0';
    RST <= '0';
    SET <= '0';
    OE <= '1';
    A <= '0';
    B <= '0';
    IO <= (others => 'Z');
    IO(19) <= '0';
    wait for 100 ns;

    -- Registers are reset at power-up
    assert IO(23) = '0';
    assert IO(22) = '1';
    assert IO(17) = '0';
    assert IO(16) = '1';

    -- Combinatorial outputs
    assert IO(21) = '0';
    assert IO(20) = '1';
    assert IO(15) = '1';
    assert IO(14) = '0';
    A <= '1';
    wait for 14 ns;
    assert IO(14) = '0';
    wait for 1 ns;
    assert IO(14) = '1';
    assert IO(21) = '0';
    B <= '1';
    wait for 14 ns;
    assert IO(21) = '0';
    assert IO(20) = '1';
    wait for 1 ns;
    assert IO(21) = '1';
    assert IO(20) = '0';
    assert IO(14) = '0';

    -- Feedback from an output pin, one more propagation delay later
    wait for 14 ns;
    assert IO(15) = '1';
    wait for 1 ns;
    assert IO(15) = '0';

    -- Input through a pin whose output is disabled
    assert IO(18) = '0';
    IO(19) <= '1';
    wait for 15 ns;
    assert IO(18) = '1';

    -- Registered outputs change after the rising clock edge
    D <= '1';
    wait for 10 ns;
    assert IO(23) = '0';
    CLK <= '1';
    wait for 7 ns;
    assert IO(23) = '0';
    assert IO(22) = '1';
    assert IO(17) = '0';
    wait for 1 ns;
    assert IO(23) = '1';
    assert IO(22) = '0';
    assert IO(17) = '1';

    -- Register feedback to combinatorial output takes t_CF + t_PD
    wait for 9 ns;
    assert IO(16) = '1';
    wait for 1 ns;
    assert IO(16) = '0';

    -- Nothing happens on the falling clock edge
    D <= '0';
    CLK <= '0';
    wait for 50 ns;
    assert IO(23) = '1';
    assert IO(17) = '1';

    -- The hold time is zero, so an input may change along with the clock
    CLK <= '1';
    D <= '1';
    wait for 20 ns;
    assert IO(23) = '0';
    assert IO(22) = '1';
    assert IO(17) = '0';
    CLK <= '0';
    wait for 20 ns;

    -- Disable outputs
    OE <= '0';
    wait for 14 ns;
    assert IO(23) = '0';
    assert IO(20) = '0';
    wait for 1 ns;
    assert IO(23) = 'Z';
    assert IO(20) = 'Z';
    assert IO(22) = '1';

    -- The pin-keeper circuit holds the last level of a floating pin
    wait for 50 ns;
    assert IO(15) = '0';
    IO(20) <= '1';
    wait for 15 ns;
    assert IO(15) = '1';
    IO(20) <= 'Z';
    wait for 50 ns;
    assert IO(15) = '1';

    -- The register is clocked even though its output is disabled
    CLK <= '1';
    wait for 20 ns;
    CLK <= '0';
    assert IO(23) = 'Z';
    assert IO(22) = '0';

    -- Enable outputs
    OE <= '1';
    wait for 14 ns;
    assert IO(23) = 'Z';
    assert IO(20) = 'Z';
    wait for 1 ns;
    assert IO(23) = '1';
    assert IO(20) = '0';

    -- Asynchronous reset
    RST <= '1';
    wait for 19 ns;
    assert IO(23) = '1';
    assert IO(22) = '0';
    assert IO(17) = '1';
    wait for 1 ns;
    assert IO(23) = '0';
    assert IO(22) = '1';
    assert IO(17) = '0';

    -- Reset overrides the clock and the synchronous preset
    SET <= '1';
    wait for 20 ns;
    CLK <= '1';
    wait for 20 ns;
    assert IO(23) = '0';
    assert IO(17) = '0';
    CLK <= '0';
    RST <= '0';
    D <= '0';
    wait for 50 ns;

    -- Preset is synchronous, and overrides the logic terms
    assert IO(23) = '0';
    assert IO(22) = '1';
    CLK <= '1';
    wait for 7 ns;
    assert IO(23) = '0';
    wait for 1 ns;
    assert IO(23) = '1';
    assert IO(22) = '0';
    assert IO(17) = '1';
    wait for 12 ns;
    CLK <= '0';
    wait for 20 ns;
    CLK <= '1';
    wait for 20 ns;
    assert IO(17) = '1';
    CLK <= '0';

    -- Normal operation resumes after the preset
    SET <= '0';
    wait for 20 ns;
    CLK <= '1';
    wait for 20 ns;
    assert IO(23) = '0';
    assert IO(22) = '1';
    assert IO(17) = '0';

    --
    report "ATF22V10C tests complete" severity note;
    wait;
  end process;
end architecture behavior;
