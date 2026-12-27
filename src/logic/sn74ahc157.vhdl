library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC157
-- Quadruple 2-Line to 1-Line Data Selectors/Multiplexers
--
-- Works like the SN74HC157, but with different timing.

entity sn74ahc157 is
  generic (
    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd_AB_Y: Time := 8.4 ns;    -- From A or B to Y
    constant t_pd_SEL_Y: Time := 10.1 ns;  -- From SEL to any Y
    constant t_pd_G_Y: Time := 10.6 ns);   -- From G to any Y

  port (
    SEL : in std_ulogic;    -- low: select A, high: select B
    G : in std_ulogic;      -- active low, all outputs are low when inactive
    A, B : in std_ulogic_vector(4 downto 1);
    Y : out std_ulogic_vector(4 downto 1));
end entity sn74ahc157;

architecture behavioral of sn74ahc157 is
begin
  chip: entity work.sn74hc157(behavioral)
    generic map (
      t_pd_AB_Y => t_pd_AB_Y,
      t_pd_SEL_Y => t_pd_SEL_Y,
      t_pd_G_Y => t_pd_G_Y)
    port map (
      SEL => SEL,
      G => G,
      A => A,
      B => B,
      Y => Y);
end architecture behavioral;
