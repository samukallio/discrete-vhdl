library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC4066
-- Quadruple Bilateral Analog Switch
--
-- Works like the SN74HC4066, but with different timing.

entity sn74ahc4066 is
  generic (
    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd: Time := 6 ns;     -- From A to B, or B to A
    constant t_on: Time := 12 ns;    -- From C high to A or B
    constant t_off: Time := 12 ns);  -- From C low to A or B

  port (
    C : in std_ulogic_vector(4 downto 1);               -- active high
    A, B : inout std_logic_vector(4 downto 1) := "ZZZZ");
end entity sn74ahc4066;

architecture behavioral of sn74ahc4066 is
begin
  chip: entity work.sn74hc4066(behavioral)
    generic map (
      t_pd => t_pd,
      t_on => t_on,
      t_off => t_off)
    port map (
      C => C,
      A => A,
      B => B);
end architecture behavioral;
