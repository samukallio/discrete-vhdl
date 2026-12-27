library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC4040
-- 12-Bit Asynchronous (Ripple-Carry) Binary Counter

entity sn74hc4040 is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    constant t_w_CLK: Time := 18 ns;    -- Pulse duration (CLK H/L)
    constant t_w_CLR: Time := 14 ns;    -- Pulse duration (CLR H)
    constant t_su_CLR: Time := 12 ns;   -- CLR inactive before CLK falling edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_CLK_QA: Time := 30 ns;
    constant t_pd_CLR_Q: Time := 28 ns;

    -- Delay from each output to the next. The SN74HC4040 datasheet doesn't
    -- specify this, so the default is taken from the TI CD74HC4040 datasheet.
    constant t_pd_Q_Q: Time := 15 ns);

  port (
    CLK : in std_ulogic;    -- counts on the falling edge
    CLR : in std_ulogic;    -- active high, asynchronous
    Q : out std_ulogic_vector(11 downto 0) := (others => '0')); -- Q(0) = QA
end entity sn74hc4040;

architecture behavioral of sn74hc4040 is
begin
  process ( CLK, CLR )
    variable count, next_count : unsigned(11 downto 0) := (others => '0');
  begin
    if CLK'event then
      assert CLK'delayed'stable(t_w_CLK)
        report "clock pulse duration: t_w_CLK = " &
          Time'image(CLK'delayed'last_event) & " < " & Time'image(t_w_CLK)
        severity error;
    end if;

    if falling_edge(CLR) then
      assert CLR'delayed'stable(t_w_CLR)
        report "CLR pulse duration: t_w_CLR = " &
          Time'image(CLR'delayed'last_event) & " < " & Time'image(t_w_CLR)
        severity error;
    end if;

    if CLR = '1' then
      count := (others => '0');
      if CLR'event then
        Q <= transport (Q'range => '0') after t_pd_CLR_Q;
      end if;

    elsif falling_edge(CLK) then
      assert CLR'stable(t_su_CLR)
        report "CLR inactive before clock edge: t_su_CLR = " &
          Time'image(CLR'last_event) & " < " & Time'image(t_su_CLR)
        severity error;

      -- The change ripples through the stages, so each output that changes
      -- does so one stage delay later than the previous one.
      next_count := count + 1;
      for i in Q'range loop
        if next_count(i) /= count(i) then
          Q(i) <= transport next_count(i) after t_pd_CLK_QA + i * t_pd_Q_Q;
        end if;
      end loop;
      count := next_count;
    end if;
  end process;
end architecture behavioral;
