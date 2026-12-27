library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC74
-- Dual D-Type Positive-Edge-Triggered Flip-Flops With Clear and Preset
--
-- Works like the SN74HC74, but with different timing.

entity sn74ahc74 is
  generic (
    -- Timing requirements (default: VCC = 5 V +- 0.5 V, 25 degrees)
    constant t_w_PRE: Time := 5 ns;   -- Pulse width (PRE low)
    constant t_w_CLR: Time := 5 ns;   -- Pulse width (CLR low)
    constant t_w_CLK: Time := 5 ns;   -- Pulse width (CLK high or low)
    constant t_su_D: Time := 5 ns;    -- Data stable before CLK
    constant t_su_PRE: Time := 3 ns;  -- PRE inactive before CLK
    constant t_su_CLR: Time := 3 ns;  -- CLR inactive before CLK
    constant t_h_D: Time := 0.5 ns;   -- Hold time after CLK edge

    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd_PRE_Q: Time := 9.7 ns;   -- PRE to Q or !Q
    constant t_pd_CLR_Q: Time := 9.7 ns;   -- CLR to Q or !Q
    constant t_pd_CLK_Q: Time := 9.3 ns);  -- CLK to Q or !Q

  port (
    D1, CLK1, CLR1, PRE1 : in std_ulogic;
    Q1, notQ1 : out std_ulogic;
    D2, CLK2, CLR2, PRE2 : in std_ulogic;
    Q2, notQ2 : out std_ulogic );
end entity sn74ahc74;

architecture behavioral of sn74ahc74 is
begin
  chip: entity work.sn74hc74(behavioral)
    generic map (
      t_w_PRE => t_w_PRE,
      t_w_CLR => t_w_CLR,
      t_w_CLK => t_w_CLK,
      t_su_D => t_su_D,
      t_su_PRE => t_su_PRE,
      t_su_CLR => t_su_CLR,
      t_h_D => t_h_D,
      t_pd_PRE_Q => t_pd_PRE_Q,
      t_pd_CLR_Q => t_pd_CLR_Q,
      t_pd_CLK_Q => t_pd_CLK_Q)
    port map (
      D1 => D1,
      CLK1 => CLK1,
      CLR1 => CLR1,
      PRE1 => PRE1,
      Q1 => Q1,
      notQ1 => notQ1,
      D2 => D2,
      CLK2 => CLK2,
      CLR2 => CLR2,
      PRE2 => PRE2,
      Q2 => Q2,
      notQ2 => notQ2);
end architecture behavioral;
