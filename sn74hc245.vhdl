library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Octal Bus Transceivers With 3-state Outputs
entity SN74HC245 is
  -- maximum delays at VCC = 4.5V, CL = 50 pF
  generic (
    -- switching characteristics
    constant t_pd: Time := 26 ns;     -- from A to B or B to A
    constant t_en: Time := 58 ns;     -- from OE falling edge to any A or B
    constant t_dis: Time := 50 ns);   -- from OE rising edge to any A or B

  port (
    OE : in std_ulogic;     -- active low
    DIR : in std_ulogic;    -- high: A to B, low: B to A
    A, B : inout std_logic_vector(7 downto 0) := "ZZZZZZZZ");
end entity SN74HC245;

architecture behavioral of SN74HC245 is
begin
  -- Each side has its own driver, which is released whenever the device is
  -- disabled or that side is the input. A change of DIR is assumed to take
  -- as long as a change of OE.

  -- Drive A from B
  process ( OE, DIR, B )
    variable delay : Time;
  begin
    if OE = '0' and DIR = '0' then
      delay := maximum(0 ns, t_pd - B'last_event);
      delay := maximum(delay, t_en - OE'last_event);
      delay := maximum(delay, t_en - DIR'last_event);
      A <= transport B after delay;
    elsif OE'event or DIR'event then
      A <= transport "ZZZZZZZZ" after t_dis;
    end if;
  end process;

  -- Drive B from A
  process ( OE, DIR, A )
    variable delay : Time;
  begin
    if OE = '0' and DIR = '1' then
      delay := maximum(0 ns, t_pd - A'last_event);
      delay := maximum(delay, t_en - OE'last_event);
      delay := maximum(delay, t_en - DIR'last_event);
      B <= transport A after delay;
    elsif OE'event or DIR'event then
      B <= transport "ZZZZZZZZ" after t_dis;
    end if;
  end process;
end architecture behavioral;
