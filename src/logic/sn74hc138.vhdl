library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC138
-- 3-Line to 8-Line Decoder/Demultiplexer

entity sn74hc138 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_ABC_Y: Time := 36 ns;   -- From A,B,C to any Y
    constant t_pd_G_Y: Time := 31 ns);    -- From G1,G2A,G2B to any Y

  port (
    ABC : in unsigned(2 downto 0);        -- A is the least significant bit
    G1 : in std_ulogic;                   -- active high
    G2A, G2B : in std_ulogic;             -- active low
    Y : out std_ulogic_vector(7 downto 0));
end entity sn74hc138;

architecture behavioral of sn74hc138 is
begin
  process ( ABC, G1, G2A, G2B )
    variable delay : Time;
    variable selected : std_ulogic_vector(7 downto 0);
  begin
    delay := maximum(0 ns, t_pd_G_Y - G1'last_event);
    delay := maximum(delay, t_pd_G_Y - G2A'last_event);
    delay := maximum(delay, t_pd_G_Y - G2B'last_event);

    if G1 = '0' or G2A = '1' or G2B = '1' then
      -- Disabled: the select inputs don't matter.
      Y <= transport "11111111" after delay;

    else
      delay := maximum(delay, t_pd_ABC_Y - ABC'last_event);

      if G1 = '1' and G2A = '0' and G2B = '0' and not is_x(ABC) then
        selected := "11111111";
        selected(to_integer(ABC)) := '0';
      else
        selected := "XXXXXXXX";
      end if;

      Y <= transport selected after delay;
    end if;
  end process;
end architecture behavioral;
