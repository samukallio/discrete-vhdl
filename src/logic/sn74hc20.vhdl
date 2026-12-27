library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC20
-- Dual 4-Input NAND Gates

entity sn74hc20 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 22 ns);  -- From A, B, C or D to Y

  port (
    A, B, C, D : in std_ulogic_vector(2 downto 1);
    Y : out std_ulogic_vector(2 downto 1));
end entity sn74hc20;

architecture behavioral of sn74hc20 is
begin
  gates: for i in Y'range generate
    Y(i) <= transport not (A(i) and B(i) and C(i) and D(i)) after t_pd;
  end generate;
end architecture behavioral;
