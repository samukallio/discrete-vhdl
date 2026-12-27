library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC14
-- Hex Inverters With Schmitt-Trigger Inputs
--
-- Works like the SN74HC14, but with different timing.

entity sn74ahc14 is
  generic (
    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd: Time := 10.6 ns);  -- From A to Y

  port (
    A : in std_ulogic_vector(6 downto 1);
    Y : out std_ulogic_vector(6 downto 1));
end entity sn74ahc14;

architecture behavioral of sn74ahc14 is
begin
  chip: entity work.sn74hc14(behavioral)
    generic map (
      t_pd => t_pd)
    port map (
      A => A,
      Y => Y);
end architecture behavioral;
