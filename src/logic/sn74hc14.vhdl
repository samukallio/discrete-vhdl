library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC14
-- Hex Inverters With Schmitt-Trigger Inputs

entity sn74hc14 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 25 ns);  -- From A to Y

  port (
    A : in std_ulogic_vector(6 downto 1);
    Y : out std_ulogic_vector(6 downto 1));
end entity sn74hc14;

architecture behavioral of sn74hc14 is
begin
  gates: for i in A'range generate
    Y(i) <= transport not A(i) after t_pd;
  end generate;
end architecture behavioral;
