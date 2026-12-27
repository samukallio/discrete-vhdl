library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC377
-- Octal D-Type Flip-Flops With Clock Enable

entity sn74hc377 is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    constant t_w: Time := 20 ns;          -- Pulse duration (CLK H/L)
    constant t_su_D: Time := 20 ns;       -- Data setup before clock edge
    constant t_su_CLKEN: Time := 20 ns;   -- CLKEN setup before clock edge
    constant t_h_D: Time := 5 ns;         -- Data hold after clock edge
    constant t_h_CLKEN: Time := 5 ns;     -- CLKEN hold after clock edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 32 ns);        -- From CLK to any Q

  port (
    CLK : in std_ulogic;
    CLKEN : in std_ulogic;    -- active low, clock edges are ignored when high
    D : in std_ulogic_vector(7 downto 0);
    Q : out std_ulogic_vector(7 downto 0));
end entity sn74hc377;

architecture behavioral of sn74hc377 is
  procedure check_timing(name: string; actual, required: Time) is
  begin
    assert actual >= required
      report name & " = " & Time'image(actual) & " < " & Time'image(required)
      severity error;
  end procedure;
begin
  process ( CLK, CLKEN, D )
    -- Time of the last clock edge, and of the last one that stored data
    variable last_edge_time, last_store_time : Time := -1 ms;
  begin
    if CLK'event then
      check_timing("clock pulse duration: t_w", CLK'delayed'last_event, t_w);
    end if;

    if rising_edge(CLK) then
      check_timing("CLKEN stable before clock edge: t_su_CLKEN",
        CLKEN'last_event, t_su_CLKEN);
      last_edge_time := now;

      if CLKEN = '0' then
        check_timing("data stable before clock edge: t_su_D",
          D'last_event, t_su_D);
        last_store_time := now;

        Q <= transport D after t_pd;
      elsif CLKEN /= '1' then
        Q <= transport "XXXXXXXX" after t_pd;
      end if;
    end if;

    if CLKEN'event then
      check_timing("CLKEN hold after clock edge: t_h_CLKEN",
        now - last_edge_time, t_h_CLKEN);
    end if;

    if D'event then
      check_timing("data hold after clock edge: t_h_D",
        now - last_store_time, t_h_D);
    end if;
  end process;
end architecture behavioral;
