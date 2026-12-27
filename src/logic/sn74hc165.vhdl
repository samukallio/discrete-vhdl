library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC165
-- 8-Bit Parallel-Load Shift Register

entity sn74hc165 is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    constant t_w_SH_LD: Time := 16 ns;    -- Pulse duration (SH_LD L)
    constant t_w_CLK: Time := 16 ns;      -- Pulse duration (CLK H/L)
    constant t_su_SH_LD: Time := 16 ns;   -- SH_LD high before clock edge
    constant t_su_SER: Time := 8 ns;      -- SER setup before clock edge
    constant t_su_INH_L: Time := 20 ns;   -- CLK_INH low before CLK rising edge
    constant t_su_INH_H: Time := 8 ns;    -- CLK_INH high before CLK rising edge
    constant t_su_D: Time := 20 ns;       -- Data setup before SH_LD rising edge
    constant t_h_SER: Time := 5 ns;       -- SER hold after clock edge
    constant t_h_D: Time := 5 ns;         -- Data hold after SH_LD rising edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_SH_LD_QH: Time := 30 ns;
    constant t_pd_CLK_QH: Time := 30 ns;
    constant t_pd_D_QH: Time := 30 ns);

  port (
    -- The register is clocked by the rising edge of (CLK or CLK_INH), so
    -- holding either one high inhibits the other.
    CLK, CLK_INH : in std_ulogic;
    SH_LD : in std_ulogic;                    -- high: shift, low: load
    SER : in std_ulogic;
    D : in std_ulogic_vector(7 downto 0);     -- D(0) = A, D(7) = H
    QH, notQH : out std_ulogic);
end entity sn74hc165;

architecture behavioral of sn74hc165 is
  -- R(0) is the first stage (A), R(7) is the output stage (H)
  signal R : std_ulogic_vector(7 downto 0);

  procedure check_timing(name: string; actual, required: Time) is
  begin
    assert actual >= required
      report name & " = " & Time'image(actual) & " < " & Time'image(required)
      severity error;
  end procedure;
begin
  process ( CLK, CLK_INH, SH_LD, SER, D )
    variable clock, last_clock : std_ulogic := 'U';
    variable last_edge_time : Time := -1 ms;
  begin
    clock := CLK or CLK_INH;

    if CLK'event then
      check_timing("clock pulse duration: t_w_CLK",
        CLK'delayed'last_event, t_w_CLK);
    end if;

    if rising_edge(CLK) and CLK_INH = '1' then
      check_timing("CLK_INH high before clock edge: t_su_INH_H",
        CLK_INH'last_event, t_su_INH_H);
    end if;

    if rising_edge(SH_LD) then
      check_timing("SH_LD pulse duration: t_w_SH_LD",
        SH_LD'delayed'last_event, t_w_SH_LD);
      check_timing("data stable before SH_LD edge: t_su_D",
        D'last_event, t_su_D);
    end if;

    if D'event and SH_LD = '1' and SH_LD'last_value = '0' then
      check_timing("data hold after SH_LD edge: t_h_D",
        SH_LD'last_event, t_h_D);
    end if;

    if SH_LD = '0' then
      -- Loading is asynchronous, and overrides the clock.
      R <= D;
      last_edge_time := -1 ms;

    elsif last_clock = '0' and clock = '1' then
      check_timing("SH_LD high before clock edge: t_su_SH_LD",
        SH_LD'last_event, t_su_SH_LD);
      check_timing("SER stable before clock edge: t_su_SER",
        SER'last_event, t_su_SER);

      -- The two clock inputs are interchangeable, so whichever one didn't
      -- cause the edge must have been low for long enough.
      if CLK'event then
        check_timing("CLK_INH low before clock edge: t_su_INH_L",
          CLK_INH'last_event, t_su_INH_L);
      else
        check_timing("CLK low before CLK_INH edge: t_su_INH_L",
          CLK'last_event, t_su_INH_L);
      end if;

      if SH_LD = '1' then
        R <= R(6 downto 0) & SER;
        last_edge_time := now;
      else
        R <= "XXXXXXXX";
      end if;
    end if;

    if SER'event then
      check_timing("SER hold after clock edge: t_h_SER",
        now - last_edge_time, t_h_SER);
    end if;

    last_clock := clock;
  end process;

  -- QH output process
  process ( R(7) )
    variable t_pd : Time;
  begin
    if SH_LD = '0' then
      t_pd := maximum(0 ns, t_pd_SH_LD_QH - SH_LD'last_event);
      t_pd := maximum(t_pd, t_pd_D_QH - D(7)'last_event);
    else
      t_pd := t_pd_CLK_QH;
    end if;

    QH <= transport R(7) after t_pd;
    notQH <= transport not R(7) after t_pd;
  end process;
end architecture behavioral;
