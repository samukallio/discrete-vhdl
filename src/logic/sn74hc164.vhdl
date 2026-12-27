library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC164
-- 8-Bit Parallel-Out Serial Shift Register

entity sn74hc164 is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    constant t_w_CLK: Time := 16 ns;      -- Pulse duration (CLK H/L)
    constant t_w_CLR: Time := 20 ns;      -- Pulse duration (CLR L)
    constant t_su_AB: Time := 20 ns;      -- Data setup before clock edge
    constant t_su_CLR: Time := 20 ns;     -- CLR inactive before clock edge
    constant t_h_AB: Time := 5 ns;        -- Data hold after clock edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_CLR_Q: Time := 41 ns;
    constant t_pd_CLK_Q: Time := 35 ns);

  port (
    CLK : in std_ulogic;
    CLR : in std_ulogic;    -- active low, asynchronous
    A, B : in std_ulogic;   -- the serial input is (A and B)
    Q : out std_ulogic_vector(7 downto 0));   -- Q(0) = QA, the first stage
end entity sn74hc164;

architecture behavioral of sn74hc164 is
  procedure check_timing(name: string; actual, required: Time) is
  begin
    assert actual >= required
      report name & " = " & Time'image(actual) & " < " & Time'image(required)
      severity error;
  end procedure;
begin
  process ( CLK, CLR, A, B )
    variable R : std_ulogic_vector(7 downto 0);
    variable last_edge_time : Time := -1 ms;
  begin
    if CLK'event then
      check_timing("clock pulse duration: t_w_CLK",
        CLK'delayed'last_event, t_w_CLK);
    end if;

    if rising_edge(CLR) then
      check_timing("CLR pulse duration: t_w_CLR",
        CLR'delayed'last_event, t_w_CLR);
    end if;

    if CLR = '0' then
      R := "00000000";
      last_edge_time := -1 ms;
      if CLR'event then
        Q <= transport R after t_pd_CLR_Q;
      end if;

    elsif rising_edge(CLK) then
      check_timing("CLR inactive before clock edge: t_su_CLR",
        CLR'last_event, t_su_CLR);

      -- If one input has been low for long enough, the other doesn't matter.
      if not (A = '0' and A'last_event >= t_su_AB) and
         not (B = '0' and B'last_event >= t_su_AB) then
        check_timing("data stable before clock edge: t_su_AB",
          minimum(A'last_event, B'last_event), t_su_AB);
      end if;

      R := R(6 downto 0) & (A and B);
      Q <= transport R after t_pd_CLK_Q;
      last_edge_time := now;
    end if;

    if (A'event and not (B = '0' and B'last_event >= t_h_AB)) or
       (B'event and not (A = '0' and A'last_event >= t_h_AB)) then
      check_timing("data hold after clock edge: t_h_AB",
        now - last_edge_time, t_h_AB);
    end if;
  end process;
end architecture behavioral;
