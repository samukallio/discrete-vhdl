library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC86
-- Quadruple 2-Input XOR Gates
--
-- Works like the SN74HC86, but with different timing.

entity sn74ahc86 is
  generic (
    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd: Time := 8.8 ns);  -- From A or B to Y

  port (
    A, B : in std_ulogic_vector(4 downto 1);
    Y : out std_ulogic_vector(4 downto 1));
end entity sn74ahc86;

architecture behavioral of sn74ahc86 is
begin
  chip: entity work.sn74hc86(behavioral)
    generic map (
      t_pd => t_pd)
    port map (
      A => A,
      B => B,
      Y => Y);
end architecture behavioral;
