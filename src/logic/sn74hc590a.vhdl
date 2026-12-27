library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC590A
-- 8-Bit Binary Counter With 3-State Output Register

entity sn74hc590a is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    constant t_w_CLK: Time := 25 ns;      -- Pulse duration (CCLK or RCLK H/L)
    constant t_w_CCLR: Time := 20 ns;     -- Pulse duration (CCLR L)
    constant t_su_CCKEN: Time := 20 ns;   -- CCKEN setup before CCLK edge
    constant t_su_CCLR: Time := 20 ns;    -- CCLR inactive before CCLK edge
    constant t_su_CCLK: Time := 20 ns;    -- CCLK edge before RCLK edge
    constant t_h_CCKEN: Time := 10 ns;    -- CCKEN hold after CCLK edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_CCLK_RCO: Time := 30 ns;
    constant t_pd_CCLR_RCO: Time := 26 ns;
    constant t_pd_RCLK_Q: Time := 28 ns;
    constant t_en: Time := 25 ns;         -- From OE low to any Q
    constant t_dis: Time := 25 ns);       -- From OE high to any Q

  port (
    CCLK : in std_ulogic;     -- counter clock
    CCKEN : in std_ulogic;    -- counter clock enable, active low
    CCLR : in std_ulogic;     -- counter clear, active low, asynchronous
    RCLK : in std_ulogic;     -- register clock
    OE : in std_ulogic;       -- output enable, active low
    RCO : out std_ulogic := '1';    -- low while the counter is at 255
    Q : out std_logic_vector(7 downto 0) := "ZZZZZZZZ");
end entity sn74hc590a;

architecture behavioral of sn74hc590a is
  -- Internal storage register
  signal R : std_ulogic_vector(7 downto 0);

  procedure check_timing(name: string; actual, required: Time) is
  begin
    assert actual >= required
      report name & " = " & Time'image(actual) & " < " & Time'image(required)
      severity error;
  end procedure;
begin
  process ( CCLK, CCKEN, CCLR, RCLK )
    variable count, last_count : unsigned(7 downto 0) := "00000000";
    variable count_time : Time := -1 ms;
  begin
    if CCLK'event then
      check_timing("CCLK pulse duration: t_w_CLK",
        CCLK'delayed'last_event, t_w_CLK);
    end if;

    if RCLK'event then
      check_timing("RCLK pulse duration: t_w_CLK",
        RCLK'delayed'last_event, t_w_CLK);
    end if;

    if rising_edge(CCLR) then
      check_timing("CCLR pulse duration: t_w_CCLR",
        CCLR'delayed'last_event, t_w_CCLR);
    end if;

    -- Counter
    if CCLR = '0' then
      if CCLR'event then
        count := "00000000";
        count_time := -1 ms;
        RCO <= transport '1' after t_pd_CCLR_RCO;
      end if;

    elsif rising_edge(CCLK) then
      check_timing("CCLR inactive before clock edge: t_su_CCLR",
        CCLR'last_event, t_su_CCLR);
      check_timing("CCKEN stable before clock edge: t_su_CCKEN",
        CCKEN'last_event, t_su_CCKEN);

      if CCKEN = '0' then
        last_count := count;
        count := count + 1;
        count_time := now;

        if count = 255 then
          RCO <= transport '0' after t_pd_CCLK_RCO;
        else
          RCO <= transport '1' after t_pd_CCLK_RCO;
        end if;
      end if;
    end if;

    if CCKEN'event then
      check_timing("CCKEN hold after clock edge: t_h_CCKEN",
        now - count_time, t_h_CCKEN);
    end if;

    -- Register. If both clocks are connected together, it stores the state of
    -- the counter before the clock edge.
    if rising_edge(RCLK) then
      if count_time = now then
        R <= std_ulogic_vector(last_count);
      else
        check_timing("CCLK edge before RCLK edge: t_su_CCLK",
          now - count_time, t_su_CCLK);
        R <= std_ulogic_vector(count);
      end if;
    end if;
  end process;

  -- Drive the outputs
  process ( R, OE )
  begin
    if falling_edge(OE) or (OE = '0' and R'event) then
      Q <= transport R after maximum(maximum(0 ns,
        t_en - OE'last_event),
        t_pd_RCLK_Q - R'last_event);
    end if;

    if rising_edge(OE) then
      Q <= transport "ZZZZZZZZ" after t_dis;
    end if;
  end process;
end architecture behavioral;
