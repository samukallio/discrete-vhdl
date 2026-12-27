library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC166
-- 8-Bit Parallel-Load Shift Register

entity sn74hc166 is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    -- The hold time of SH_LD and CLK_INH is zero.
    constant t_w_CLK: Time := 16 ns;      -- Pulse duration (CLK H/L)
    constant t_w_CLR: Time := 20 ns;      -- Pulse duration (CLR L)
    constant t_su_SH_LD: Time := 29 ns;   -- SH_LD setup before clock edge
    constant t_su_SER: Time := 16 ns;     -- SER setup before clock edge
    constant t_su_INH: Time := 20 ns;     -- CLK_INH low before CLK rising edge
    constant t_su_D: Time := 16 ns;       -- Data setup before clock edge
    constant t_su_CLR: Time := 8 ns;      -- CLR inactive before clock edge
    constant t_h_SER: Time := 5 ns;       -- SER hold after clock edge
    constant t_h_D: Time := 5 ns;         -- Data hold after clock edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_CLR_QH: Time := 24 ns;
    constant t_pd_CLK_QH: Time := 30 ns);

  port (
    -- The register is clocked by the rising edge of (CLK or CLK_INH), so
    -- holding either one high inhibits the other.
    CLK, CLK_INH : in std_ulogic;
    CLR : in std_ulogic;                      -- active low, asynchronous
    SH_LD : in std_ulogic;                    -- high: shift, low: load
    SER : in std_ulogic;
    D : in std_ulogic_vector(7 downto 0);     -- D(0) = A, D(7) = H
    QH : out std_ulogic);
end entity sn74hc166;

architecture behavioral of sn74hc166 is
  -- R(0) is the first stage (A), R(7) is the output stage (H)
  signal R : std_ulogic_vector(7 downto 0);
begin
  process ( CLK, CLK_INH, CLR, SER, D )
    type edge_type is (none, shift, load);
    variable clock, last_clock : std_ulogic := 'U';
    variable last_edge : edge_type := none;
    variable last_edge_time : Time := 0 ns;
  begin
    clock := CLK or CLK_INH;

    if CLK'event then
      assert CLK'delayed'stable(t_w_CLK)
        report "clock pulse duration: t_w_CLK = " &
          Time'image(CLK'delayed'last_event) & " < " & Time'image(t_w_CLK)
        severity error;
    end if;

    if rising_edge(CLR) then
      assert CLR'delayed'stable(t_w_CLR)
        report "CLR pulse duration: t_w_CLR = " &
          Time'image(CLR'delayed'last_event) & " < " & Time'image(t_w_CLR)
        severity error;
    end if;

    if CLR = '0' then
      R <= "00000000";
      last_edge := none;

    elsif last_clock = '0' and clock = '1' then
      assert CLR'stable(t_su_CLR)
        report "CLR inactive before clock edge: t_su_CLR = " &
          Time'image(CLR'last_event) & " < " & Time'image(t_su_CLR)
        severity error;

      assert SH_LD'stable(t_su_SH_LD)
        report "SH_LD stable before clock edge: t_su_SH_LD = " &
          Time'image(SH_LD'last_event) & " < " & Time'image(t_su_SH_LD)
        severity error;

      -- The two clock inputs are interchangeable, so whichever one didn't
      -- cause the edge must have been low for long enough.
      if CLK'event then
        assert CLK_INH'stable(t_su_INH)
          report "CLK_INH low before clock edge: t_su_INH = " &
            Time'image(CLK_INH'last_event) & " < " & Time'image(t_su_INH)
          severity error;
      else
        assert CLK'stable(t_su_INH)
          report "CLK low before CLK_INH edge: t_su_INH = " &
            Time'image(CLK'last_event) & " < " & Time'image(t_su_INH)
          severity error;
      end if;

      if SH_LD = '1' then
        assert SER'stable(t_su_SER)
          report "SER stable before clock edge: t_su_SER = " &
            Time'image(SER'last_event) & " < " & Time'image(t_su_SER)
          severity error;

        R <= R(6 downto 0) & SER;
        last_edge := shift;

      elsif SH_LD = '0' then
        assert D'stable(t_su_D)
          report "data stable before clock edge: t_su_D = " &
            Time'image(D'last_event) & " < " & Time'image(t_su_D)
          severity error;

        R <= D;
        last_edge := load;

      else
        R <= "XXXXXXXX";
        last_edge := none;
      end if;

      last_edge_time := now;
    end if;

    -- Check hold times of the input that was used by the last clock edge
    if SER'event and last_edge = shift then
      assert now - last_edge_time >= t_h_SER
        report "SER hold after clock edge: t_h_SER = " &
          Time'image(now - last_edge_time) & " < " & Time'image(t_h_SER)
        severity error;
    end if;

    if D'event and last_edge = load then
      assert now - last_edge_time >= t_h_D
        report "data hold after clock edge: t_h_D = " &
          Time'image(now - last_edge_time) & " < " & Time'image(t_h_D)
        severity error;
    end if;

    last_clock := clock;
  end process;

  -- QH output process
  process ( R )
  begin
    if CLR = '0' then
      QH <= transport R(7) after maximum(0 ns, t_pd_CLR_QH - CLR'last_event);
    else
      QH <= transport R(7) after t_pd_CLK_QH;
    end if;
  end process;
end architecture behavioral;
