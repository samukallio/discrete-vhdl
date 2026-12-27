library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC574
-- Octal Edge-Triggered D-Type Flip-Flops With 3-State Outputs
--
-- Works like the SN74HC574, but with different timing.

entity sn74ahc574 is
  generic (
    -- Timing requirements (default: VCC = 5 V +- 0.5 V, 25 degrees)
    constant t_w: Time := 5 ns;    -- Clock pulse duration
    constant t_su: Time := 3 ns;   -- Data setup before clock edge
    constant t_h: Time := 1.5 ns;  -- Data hold after clock edge

    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd: Time := 10.6 ns;    -- From CLK to any Q
    constant t_en: Time := 11 ns;      -- From OE low to any Q
    constant t_dis: Time := 10.1 ns);  -- From OE high to any Q

  port (
    CLK, OE : in std_ulogic;
    D : in std_ulogic_vector(7 downto 0);
    Q : out std_logic_vector(7 downto 0) := "ZZZZZZZZ");
end entity sn74ahc574;

architecture behavioral of sn74ahc574 is
begin
  chip: entity work.sn74hc574(behavioral)
    generic map (
      t_w => t_w,
      t_su => t_su,
      t_h => t_h,
      t_pd => t_pd,
      t_en => t_en,
      t_dis => t_dis)
    port map (
      CLK => CLK,
      OE => OE,
      D => D,
      Q => Q);
end architecture behavioral;
