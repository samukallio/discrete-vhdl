library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC125
-- Quadruple Bus Buffer Gates With 3-State Outputs

entity sn74hc125 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 24 ns;     -- From A to Y
    constant t_en: Time := 24 ns;     -- From OE low to Y
    constant t_dis: Time := 24 ns);   -- From OE high to Y

  port (
    OE : in std_ulogic_vector(4 downto 1);    -- active low
    A : in std_ulogic_vector(4 downto 1);
    Y : out std_logic_vector(4 downto 1) := "ZZZZ");
end entity sn74hc125;

architecture behavioral of sn74hc125 is
begin
  buffers: for i in Y'range generate
    process ( OE(i), A(i) )
      variable delay : Time;
    begin
      if OE(i) = '0' then
        delay := maximum(0 ns, t_pd - A(i)'last_event);
        delay := maximum(delay, t_en - OE(i)'last_event);
        Y(i) <= transport A(i) after delay;
      elsif OE(i)'event then
        Y(i) <= transport 'Z' after t_dis;
      end if;
    end process;
  end generate;
end architecture behavioral;
