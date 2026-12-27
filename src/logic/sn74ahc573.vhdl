library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC573
-- Octal Transparent D-Type Latches With 3-State Outputs

entity sn74ahc573 is
  generic (
    -- Timing requirements (default: VCC = 5 V +- 0.5 V, 25 degrees)
    constant t_w: Time := 5 ns;         -- Pulse duration, LE high
    constant t_su: Time := 3.5 ns;      -- Data setup before LE falling edge
    constant t_h: Time := 1.5 ns;       -- Data hold after LE falling edge

    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd_D_Q: Time := 8.8 ns;
    constant t_pd_LE_Q: Time := 9.7 ns;
    constant t_en: Time := 9.7 ns;      -- From OE low to any Q
    constant t_dis: Time := 9.7 ns);    -- From OE high to any Q

  port (
    OE : in std_ulogic;       -- active low
    LE : in std_ulogic;       -- active high
    D : in std_ulogic_vector(7 downto 0);
    Q : out std_logic_vector(7 downto 0) := "ZZZZZZZZ");
end entity sn74ahc573;

architecture behavioral of sn74ahc573 is
  -- Internal latches
  signal R : std_ulogic_vector(7 downto 0);

  procedure check_timing(name: string; actual, required: Time) is
  begin
    assert actual >= required
      report name & " = " & Time'image(actual) & " < " & Time'image(required)
      severity error;
  end procedure;
begin
  process ( LE, D )
  begin
    if LE = '1' then
      R <= D;
    end if;

    if falling_edge(LE) then
      check_timing("LE pulse duration: t_w", LE'delayed'last_event, t_w);
      check_timing("data setup before LE edge: t_su", D'last_event, t_su);
    end if;

    if D'event and LE = '0' and LE'last_value = '1' then
      check_timing("data hold after LE edge: t_h", LE'last_event, t_h);
    end if;
  end process;

  -- Drive the outputs
  process ( R, OE )
    variable t_pd : Time := 0 ns;
  begin
    if R'event then
      -- The latches changed because of either LE or D.
      if LE'last_event = 0 ns then
        t_pd := t_pd_LE_Q;
      else
        t_pd := maximum(t_pd_D_Q, t_pd_LE_Q - LE'last_event);
      end if;
    end if;

    if falling_edge(OE) or (OE = '0' and R'event) then
      Q <= transport R after maximum(maximum(0 ns,
        t_en - OE'last_event),
        t_pd - R'last_event);
    end if;

    if rising_edge(OE) then
      Q <= transport "ZZZZZZZZ" after t_dis;
    end if;
  end process;
end architecture behavioral;
