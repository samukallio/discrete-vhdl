library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC04
-- Hex Inverters

entity sn74hc04 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 19 ns);  -- From A to Y

  port (
    A : in std_ulogic_vector(6 downto 1);
    Y : out std_ulogic_vector(6 downto 1));
end entity sn74hc04;

architecture behavioral of sn74hc04 is
begin
  gates: for i in Y'range generate
    Y(i) <= transport not A(i) after t_pd;
  end generate;
end architecture behavioral;
