library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC164
-- 8-Bit Parallel-Out Serial Shift Register
--
-- Works like the SN74HC164, but with different timing.

entity sn74ahc164 is
  generic (
    -- Timing requirements (default: VCC = 5 V +- 0.5 V, 25 degrees)
    constant t_w_CLK: Time := 5 ns;     -- Pulse duration (CLK H/L)
    constant t_w_CLR: Time := 5 ns;     -- Pulse duration (CLR L)
    constant t_su_AB: Time := 4.5 ns;   -- Data setup before clock edge
    constant t_su_CLR: Time := 2.5 ns;  -- CLR inactive before clock edge
    constant t_h_AB: Time := 0.5 ns;    -- Data hold after clock edge

    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd_CLR_Q: Time := 9.6 ns;
    constant t_pd_CLK_Q: Time := 11 ns);

  port (
    CLK : in std_ulogic;
    CLR : in std_ulogic;    -- active low, asynchronous
    A, B : in std_ulogic;   -- the serial input is (A and B)
    Q : out std_ulogic_vector(7 downto 0));   -- Q(0) = QA, the first stage
end entity sn74ahc164;

architecture behavioral of sn74ahc164 is
begin
  chip: entity work.sn74hc164(behavioral)
    generic map (
      t_w_CLK => t_w_CLK,
      t_w_CLR => t_w_CLR,
      t_su_AB => t_su_AB,
      t_su_CLR => t_su_CLR,
      t_h_AB => t_h_AB,
      t_pd_CLR_Q => t_pd_CLR_Q,
      t_pd_CLK_Q => t_pd_CLK_Q)
    port map (
      CLK => CLK,
      CLR => CLR,
      A => A,
      B => B,
      Q => Q);
end architecture behavioral;
