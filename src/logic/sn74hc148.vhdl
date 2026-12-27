library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74HC148
-- 8-Line to 3-Line Priority Encoder

entity sn74hc148 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_D_A: Time := 36 ns;     -- From D(1)-D(7) to any A
    constant t_pd_D_EO: Time := 30 ns;    -- From any D to EO
    constant t_pd_D_GS: Time := 38 ns;    -- From any D to GS
    constant t_pd_EI_A: Time := 39 ns;    -- From EI to any A
    constant t_pd_EI_GS: Time := 29 ns;   -- From EI to GS
    constant t_pd_EI_EO: Time := 33 ns);  -- From EI to EO

  port (
    -- All inputs and outputs are active low
    EI : in std_ulogic;
    D : in std_ulogic_vector(7 downto 0);   -- D(7) has the highest priority
    A : out std_ulogic_vector(2 downto 0);  -- complement of the input number
    GS : out std_ulogic;                    -- enabled, and any input is active
    EO : out std_ulogic);                   -- enabled, and no input is active
end entity sn74hc148;

architecture behavioral of sn74hc148 is
begin
  process ( EI, D )
    variable next_A : std_ulogic_vector(2 downto 0);
    variable next_GS, next_EO : std_ulogic;

    -- D(0) has no effect on A, so its changes don't matter for the delay to A.
    variable last_D : std_ulogic_vector(7 downto 1);
    variable last_D_time : Time := 0 ns;

    -- Delay until the effect of the latest input change. The data inputs don't
    -- matter while the chip is disabled.
    impure function delay (t_pd_EI, t_pd_D, D_last_event: Time) return Time is
      variable t_pd : Time;
    begin
      t_pd := maximum(0 ns, t_pd_EI - EI'last_event);
      if EI /= '1' then
        t_pd := maximum(t_pd, t_pd_D - D_last_event);
      end if;
      return t_pd;
    end function;
  begin
    if D(7 downto 1) /= last_D then
      last_D := D(7 downto 1);
      last_D_time := now;
    end if;

    next_A := "111";
    next_GS := '1';
    next_EO := '1';

    if EI = '0' then
      next_EO := '0';

      for i in 7 downto 0 loop
        if D(i) = '0' then
          next_A := not std_ulogic_vector(to_unsigned(i, 3));
          next_GS := '0';
          next_EO := '1';
          exit;
        elsif D(i) /= '1' then
          next_A := "XXX";
          next_GS := 'X';
          next_EO := 'X';
          exit;
        end if;
      end loop;

    elsif EI /= '1' then
      next_A := "XXX";
      next_GS := 'X';
      next_EO := 'X';
    end if;

    A <= transport next_A
      after delay(t_pd_EI_A, t_pd_D_A, now - last_D_time);
    GS <= transport next_GS
      after delay(t_pd_EI_GS, t_pd_D_GS, D'last_event);
    EO <= transport next_EO
      after delay(t_pd_EI_EO, t_pd_D_EO, D'last_event);
  end process;
end architecture behavioral;
