library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC193
-- 4-Bit Synchronous Up/Down Binary Counter (Dual Clock With Clear)

entity sn74hc193 is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    constant t_w_CLR: Time := 24 ns;      -- Pulse duration (CLR H)
    constant t_w_LOAD: Time := 24 ns;     -- Pulse duration (LOAD L)
    constant t_w_CLK: Time := 24 ns;      -- Pulse duration (UP or DOWN H/L)
    constant t_su_D: Time := 22 ns;       -- Data setup before LOAD rising edge
    constant t_su_CLR: Time := 22 ns;     -- CLR inactive before UP or DOWN edge
    constant t_su_LOAD: Time := 22 ns;    -- LOAD inactive before UP or DOWN edge
    constant t_h_D: Time := 5 ns;         -- Data hold after LOAD rising edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    -- The datasheet doesn't specify the delay from D to Q while LOAD is low, or
    -- from LOAD and CLR to CO and BO. The delay from LOAD or CLR to Q is used.
    constant t_pd_UP_CO: Time := 33 ns;
    constant t_pd_DOWN_BO: Time := 33 ns;
    constant t_pd_CLK_Q: Time := 50 ns;   -- From UP or DOWN to any Q
    constant t_pd_LOAD_Q: Time := 52 ns;
    constant t_pd_CLR_Q: Time := 48 ns);

  port (
    -- Counts on the rising edge of UP or DOWN. The other one must be high.
    UP, DOWN : in std_ulogic;
    CLR : in std_ulogic;      -- active high, asynchronous, overrides LOAD
    LOAD : in std_ulogic;     -- active low, asynchronous
    D : in std_ulogic_vector(3 downto 0);
    Q : out std_ulogic_vector(3 downto 0) := "0000";
    CO : out std_ulogic := '1';     -- low while Q = 15 and UP is low
    BO : out std_ulogic := '1');    -- low while Q = 0 and DOWN is low
end entity sn74hc193;

architecture behavioral of sn74hc193 is
  procedure check_timing(name: string; actual, required: Time) is
  begin
    assert actual >= required
      report name & " = " & Time'image(actual) & " < " & Time'image(required)
      severity error;
  end procedure;
begin
  process ( UP, DOWN, CLR, LOAD, D )
    variable count, next_count : std_ulogic_vector(3 downto 0) := "0000";
    variable last_CO, last_BO, next_CO, next_BO : std_ulogic := '1';
    variable t_pd_Q, t_pd_CO, t_pd_BO : Time;
  begin
    if UP'event then
      check_timing("UP pulse duration: t_w_CLK",
        UP'delayed'last_event, t_w_CLK);
    end if;

    if DOWN'event then
      check_timing("DOWN pulse duration: t_w_CLK",
        DOWN'delayed'last_event, t_w_CLK);
    end if;

    if falling_edge(CLR) then
      check_timing("CLR pulse duration: t_w_CLR",
        CLR'delayed'last_event, t_w_CLR);
    end if;

    if rising_edge(LOAD) then
      check_timing("LOAD pulse duration: t_w_LOAD",
        LOAD'delayed'last_event, t_w_LOAD);
      check_timing("data stable before LOAD edge: t_su_D",
        D'last_event, t_su_D);
    end if;

    if D'event and LOAD = '1' and LOAD'last_value = '0' then
      check_timing("data hold after LOAD edge: t_h_D",
        LOAD'last_event, t_h_D);
    end if;

    next_count := count;
    t_pd_Q := t_pd_CLK_Q;
    t_pd_CO := t_pd_UP_CO;
    t_pd_BO := t_pd_DOWN_BO;

    if CLR = '1' then
      next_count := "0000";
      t_pd_Q := t_pd_CLR_Q;

    elsif LOAD = '0' then
      next_count := D;
      t_pd_Q := t_pd_LOAD_Q;

    elsif rising_edge(UP) or rising_edge(DOWN) then
      check_timing("CLR inactive before clock edge: t_su_CLR",
        CLR'last_event, t_su_CLR);
      check_timing("LOAD inactive before clock edge: t_su_LOAD",
        LOAD'last_event, t_su_LOAD);

      if DOWN = '1' and not DOWN'event then
        next_count := std_ulogic_vector(unsigned(count) + 1);
      elsif UP = '1' and not UP'event then
        next_count := std_ulogic_vector(unsigned(count) - 1);
      else
        report "UP and DOWN must not be low at the same time"
          severity error;
        next_count := "XXXX";
      end if;
    end if;

    if next_count /= count then
      Q <= transport next_count after t_pd_Q;

      if CLR = '1' or LOAD = '0' then
        t_pd_CO := t_pd_Q;
        t_pd_BO := t_pd_Q;
      end if;
    end if;
    count := next_count;

    -- Carry and borrow outputs
    if UP = '1' then
      next_CO := '1';
    elsif is_x(count) or UP /= '0' then
      next_CO := 'X';
    elsif count = "1111" then
      next_CO := '0';
    else
      next_CO := '1';
    end if;

    if DOWN = '1' then
      next_BO := '1';
    elsif is_x(count) or DOWN /= '0' then
      next_BO := 'X';
    elsif count = "0000" then
      next_BO := '0';
    else
      next_BO := '1';
    end if;

    if next_CO /= last_CO then
      CO <= transport next_CO after t_pd_CO;
    end if;
    if next_BO /= last_BO then
      BO <= transport next_BO after t_pd_BO;
    end if;
    last_CO := next_CO;
    last_BO := next_BO;
  end process;
end architecture behavioral;
