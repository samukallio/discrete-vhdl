library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC573
-- Octal Transparent D-Type Latches With 3-State Outputs
--
-- Works like the SN74HC573, but with different timing.

entity sn74ahc573 is
  generic (
    -- Timing requirements (default: VCC = 5 V +- 0.5 V, 25 degrees)
    constant t_w: Time := 5 ns;     -- Pulse duration, LE high
    constant t_su: Time := 3.5 ns;  -- Data setup before LE falling edge
    constant t_h: Time := 1.5 ns;   -- Data hold after LE falling edge

    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd_D_Q: Time := 8.8 ns;
    constant t_pd_LE_Q: Time := 9.7 ns;
    constant t_en: Time := 9.7 ns;       -- From OE low to any Q
    constant t_dis: Time := 9.7 ns);     -- From OE high to any Q

  port (
    OE : in std_ulogic;       -- active low
    LE : in std_ulogic;       -- active high
    D : in std_ulogic_vector(7 downto 0);
    Q : out std_logic_vector(7 downto 0) := "ZZZZZZZZ");
end entity sn74ahc573;

architecture behavioral of sn74ahc573 is
begin
  chip: entity work.sn74hc573(behavioral)
    generic map (
      t_w => t_w,
      t_su => t_su,
      t_h => t_h,
      t_pd_D_Q => t_pd_D_Q,
      t_pd_LE_Q => t_pd_LE_Q,
      t_en => t_en,
      t_dis => t_dis)
    port map (
      OE => OE,
      LE => LE,
      D => D,
      Q => Q);
end architecture behavioral;
