library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC157
-- Quadruple 2-Line to 1-Line Data Selectors/Multiplexers

entity sn74hc157 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_AB_Y: Time := 25 ns;    -- From A or B to Y
    constant t_pd_SEL_Y: Time := 25 ns;   -- From SEL to any Y
    constant t_pd_G_Y: Time := 23 ns);    -- From G to any Y

  port (
    SEL : in std_ulogic;    -- low: select A, high: select B
    G : in std_ulogic;      -- active low, all outputs are low when inactive
    A, B : in std_ulogic_vector(4 downto 1);
    Y : out std_ulogic_vector(4 downto 1));
end entity sn74hc157;

architecture behavioral of sn74hc157 is
begin
  process ( SEL, G, A, B )
    variable delay : Time;
    variable selected : std_ulogic_vector(4 downto 1);
  begin
    delay := maximum(0 ns, t_pd_G_Y - G'last_event);

    if G = '1' then
      -- Disabled: the other inputs don't matter.
      Y <= transport "0000" after delay;

    else
      delay := maximum(delay, t_pd_SEL_Y - SEL'last_event);

      if SEL = '0' then
        selected := A;
        delay := maximum(delay, t_pd_AB_Y - A'last_event);
      elsif SEL = '1' then
        selected := B;
        delay := maximum(delay, t_pd_AB_Y - B'last_event);
      else
        selected := "XXXX";
      end if;

      if G /= '0' then
        selected := "XXXX";
      end if;

      Y <= transport selected after delay;
    end if;
  end process;
end architecture behavioral;
