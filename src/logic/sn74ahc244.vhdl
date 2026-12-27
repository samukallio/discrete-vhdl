library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC244
-- Octal Buffers and Line Drivers With 3-State Outputs
--
-- Works like the SN74HC244, but with different timing.

entity sn74ahc244 is
  generic (
    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd: Time := 7.5 ns;
    constant t_en: Time := 9.3 ns;
    constant t_dis: Time := 9.2 ns);

  port (
    -- OE1 and OE2 are active low
    OE1, OE2 : in std_ulogic;
    A1, A2 : in std_ulogic_vector(3 downto 0);
    Y1, Y2 : out std_logic_vector(3 downto 0) := "ZZZZ");
end entity sn74ahc244;

architecture behavioral of sn74ahc244 is
begin
  chip: entity work.sn74hc244(behavioral)
    generic map (
      t_pd => t_pd,
      t_en => t_en,
      t_dis => t_dis)
    port map (
      OE1 => OE1,
      OE2 => OE2,
      A1 => A1,
      A2 => A2,
      Y1 => Y1,
      Y2 => Y2);
end architecture behavioral;
