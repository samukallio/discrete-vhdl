library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC125
-- Quadruple Bus Buffer Gates With 3-State Outputs
--
-- Works like the SN74HC125, but with different timing.

entity sn74ahc125 is
  generic (
    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd: Time := 7.5 ns;    -- From A to Y
    constant t_en: Time := 7.1 ns;    -- From OE low to Y
    constant t_dis: Time := 8.8 ns);  -- From OE high to Y

  port (
    OE : in std_ulogic_vector(4 downto 1);    -- active low
    A : in std_ulogic_vector(4 downto 1);
    Y : out std_logic_vector(4 downto 1) := "ZZZZ");
end entity sn74ahc125;

architecture behavioral of sn74ahc125 is
begin
  chip: entity work.sn74hc125(behavioral)
    generic map (
      t_pd => t_pd,
      t_en => t_en,
      t_dis => t_dis)
    port map (
      OE => OE,
      A => A,
      Y => Y);
end architecture behavioral;
