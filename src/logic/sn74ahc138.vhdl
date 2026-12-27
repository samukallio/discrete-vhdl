library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC138
-- 3-Line to 8-Line Decoder/Demultiplexer
--
-- Works like the SN74HC138, but with different timing.

entity sn74ahc138 is
  generic (
    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd_ABC_Y: Time := 10.1 ns;  -- From A,B,C to any Y
    constant t_pd_G_Y: Time := 10.1 ns);   -- From G1,G2A,G2B to any Y

  port (
    ABC : in unsigned(2 downto 0);        -- A is the least significant bit
    G1 : in std_ulogic;                   -- active high
    G2A, G2B : in std_ulogic;             -- active low
    Y : out std_ulogic_vector(7 downto 0));
end entity sn74ahc138;

architecture behavioral of sn74ahc138 is
begin
  chip: entity work.sn74hc138(behavioral)
    generic map (
      t_pd_ABC_Y => t_pd_ABC_Y,
      t_pd_G_Y => t_pd_G_Y)
    port map (
      ABC => ABC,
      G1 => G1,
      G2A => G2A,
      G2B => G2B,
      Y => Y);
end architecture behavioral;
