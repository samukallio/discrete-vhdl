library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC541
-- Octal Buffers and Line Drivers With 3-State Outputs

entity sn74hc541 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 23 ns;     -- From A to Y
    constant t_en: Time := 30 ns;     -- From OE1 or OE2 low to Y
    constant t_dis: Time := 30 ns);   -- From OE1 or OE2 high to Y

  port (
    -- Active low, and the outputs are enabled only when both are low
    OE1, OE2 : in std_ulogic;
    A : in std_ulogic_vector(7 downto 0);     -- A1 is A(0)
    Y : out std_logic_vector(7 downto 0) := "ZZZZZZZZ");
end entity sn74hc541;

architecture behavioral of sn74hc541 is
begin
  process ( OE1, OE2, A )
    variable delay : Time;
  begin
    if OE1 = '0' and OE2 = '0' then
      delay := maximum(0 ns, t_pd - A'last_event);
      delay := maximum(delay, t_en - OE1'last_event);
      delay := maximum(delay, t_en - OE2'last_event);
      Y <= transport A after delay;
    elsif OE1'event or OE2'event then
      Y <= transport "ZZZZZZZZ" after t_dis;
    end if;
  end process;
end architecture behavioral;
