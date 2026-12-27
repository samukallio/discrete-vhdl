library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC244
-- Octal Buffers and Line Drivers With 3-State Outputs

entity sn74hc244 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 29 ns;
    constant t_en: Time := 38 ns;
    constant t_dis: Time := 38 ns;
    constant t_t: Time := 15 ns);

  port (
    -- OE1 and OE2 are active low
    OE1, OE2 : in std_ulogic;
    A1, A2 : in std_ulogic_vector(3 downto 0);
    Y1, Y2 : out std_logic_vector(3 downto 0) := "ZZZZ");
end entity sn74hc244;

architecture behavioral of sn74hc244 is
begin
  process ( OE1, A1 )
    variable delay : Time;
  begin
    if OE1 = '0' then
      delay := maximum(0 ns, t_pd - A1'last_event);
      delay := maximum(delay, t_en - OE1'last_event);
      Y1 <= transport A1 after delay;
    elsif OE1'event then
      Y1 <= transport "ZZZZ" after t_dis;
    end if;
  end process;

  process ( OE2, A2 )
    variable delay : Time;
  begin
    if OE2 = '0' then
      delay := maximum(0 ns, t_pd - A2'last_event);
      delay := maximum(delay, t_en - OE2'last_event);
      Y2 <= transport A2 after delay;
    elsif OE2'event then
      Y2 <= transport "ZZZZ" after t_dis;
    end if;
  end process;
end architecture behavioral;
