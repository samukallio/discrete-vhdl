library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC259
-- 8-Bit Addressable Latch

entity sn74hc259 is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    constant t_w_CLR: Time := 16 ns;      -- Pulse duration (CLR L)
    constant t_w_G: Time := 16 ns;        -- Pulse duration (G L)
    constant t_su: Time := 15 ns;         -- D or S setup before G rising edge
    constant t_h: Time := 5 ns;           -- D or S hold after G rising edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_CLR_Q: Time := 30 ns;
    constant t_pd_D_Q: Time := 26 ns;
    constant t_pd_S_Q: Time := 40 ns;
    constant t_pd_G_Q: Time := 34 ns);

  port (
    -- While G is low, the addressed output follows D. The other outputs hold
    -- their state if CLR is high, or are low if CLR is low.
    S : in unsigned(2 downto 0);
    D : in std_ulogic;
    G : in std_ulogic;        -- active low
    CLR : in std_ulogic;      -- active low
    Q : out std_ulogic_vector(7 downto 0));
end entity sn74hc259;

architecture behavioral of sn74hc259 is
  procedure check_timing(name: string; actual, required: Time) is
  begin
    assert actual >= required
      report name & " = " & Time'image(actual) & " < " & Time'image(required)
      severity error;
  end procedure;
begin
  process ( S, D, G, CLR )
    variable latches, next_latches : std_ulogic_vector(7 downto 0);
    variable delay : Time;
  begin
    if rising_edge(CLR) then
      check_timing("CLR pulse duration: t_w_CLR",
        CLR'delayed'last_event, t_w_CLR);
    end if;

    if rising_edge(G) then
      check_timing("G pulse duration: t_w_G", G'delayed'last_event, t_w_G);
      check_timing("data stable before G edge: t_su", D'last_event, t_su);
      check_timing("address stable before G edge: t_su", S'last_event, t_su);
    end if;

    if D'event and G = '1' and G'last_value = '0' then
      check_timing("data hold after G edge: t_h", G'last_event, t_h);
    end if;

    if S'event and G = '1' and G'last_value = '0' then
      check_timing("address hold after G edge: t_h", G'last_event, t_h);
    end if;

    next_latches := latches;
    if CLR = '0' then
      next_latches := "00000000";
    end if;
    if G = '0' and not is_x(S) then
      next_latches(to_integer(S)) := D;
    end if;
    if (CLR /= '0' and CLR /= '1') or (G /= '0' and G /= '1') or
       (G = '0' and is_x(S)) then
      next_latches := "XXXXXXXX";
    end if;

    delay := maximum(0 ns, t_pd_CLR_Q - CLR'last_event);
    if G = '0' then
      delay := maximum(delay, t_pd_D_Q - D'last_event);
      delay := maximum(delay, t_pd_S_Q - S'last_event);
      delay := maximum(delay, t_pd_G_Q - G'last_event);
    elsif G'event then
      delay := maximum(delay, t_pd_G_Q);
    end if;

    for i in Q'range loop
      if next_latches(i) /= latches(i) then
        Q(i) <= transport next_latches(i) after delay;
      end if;
    end loop;
    latches := next_latches;
  end process;
end architecture behavioral;
