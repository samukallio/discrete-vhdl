library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC245
-- Octal Bus Transceivers With 3-State Outputs
--
-- Works like the SN74HC245, but with different timing.

entity sn74ahc245 is
  generic (
    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd: Time := 7.5 ns;    -- from A to B or B to A
    constant t_en: Time := 10.6 ns;   -- from OE falling edge to any A or B
    constant t_dis: Time := 9.7 ns);  -- from OE rising edge to any A or B

  port (
    OE : in std_ulogic;     -- active low
    DIR : in std_ulogic;    -- high: A to B, low: B to A
    A, B : inout std_logic_vector(7 downto 0) := "ZZZZZZZZ");
end entity sn74ahc245;

architecture behavioral of sn74ahc245 is
begin
  chip: entity work.sn74hc245(behavioral)
    generic map (
      t_pd => t_pd,
      t_en => t_en,
      t_dis => t_dis)
    port map (
      OE => OE,
      DIR => DIR,
      A => A,
      B => B);
end architecture behavioral;
