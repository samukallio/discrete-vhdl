library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC00
-- Quadruple 2-Input NAND Gates

entity sn74hc00 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 18 ns);  -- From A or B to Y

  port (
    A, B : in std_ulogic_vector(4 downto 1);
    Y : out std_ulogic_vector(4 downto 1));
end entity sn74hc00;

architecture behavioral of sn74hc00 is
begin
  gates: for i in Y'range generate
    Y(i) <= transport not (A(i) and B(i)) after t_pd;
  end generate;
end architecture behavioral;
