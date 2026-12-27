library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC02
-- Quadruple 2-Input NOR Gates
--
-- Works like the SN74HC02, but with different timing.

entity sn74ahc02 is
  generic (
    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    -- The 25 degree maximum is missing from the datasheet (SCLS254N). This is
    -- the value of the SN74AHC00, whose other limits are the same.
    constant t_pd: Time := 7.5 ns);  -- From A or B to Y

  port (
    A, B : in std_ulogic_vector(4 downto 1);
    Y : out std_ulogic_vector(4 downto 1));
end entity sn74ahc02;

architecture behavioral of sn74ahc02 is
begin
  chip: entity work.sn74hc02(behavioral)
    generic map (
      t_pd => t_pd)
    port map (
      A => A,
      B => B,
      Y => Y);
end architecture behavioral;
