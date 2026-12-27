library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC08
-- Quadruple 2-Input AND Gates

entity sn74hc08 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 20 ns);  -- From A or B to Y

  port (
    A, B : in std_ulogic_vector(4 downto 1);
    Y : out std_ulogic_vector(4 downto 1));
end entity sn74hc08;

architecture behavioral of sn74hc08 is
begin
  gates: for i in Y'range generate
    Y(i) <= transport A(i) and B(i) after t_pd;
  end generate;
end architecture behavioral;
