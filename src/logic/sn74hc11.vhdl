library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC11
-- Triple 3-Input AND Gates

entity sn74hc11 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 20 ns);  -- From A, B or C to Y

  port (
    A, B, C : in std_ulogic_vector(3 downto 1);
    Y : out std_ulogic_vector(3 downto 1));
end entity sn74hc11;

architecture behavioral of sn74hc11 is
begin
  gates: for i in Y'range generate
    Y(i) <= transport A(i) and B(i) and C(i) after t_pd;
  end generate;
end architecture behavioral;
