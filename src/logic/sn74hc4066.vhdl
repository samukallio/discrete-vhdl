library ieee;
use ieee.std_logic_1164.all;

-- Texas Instruments SN74HC4066 (one switch)
-- Quadruple Bilateral Analog Switch
--
-- Only digital signals are modeled. The switch passes the level of whichever
-- side is driven from the outside to the other side, which may change at any
-- time. A strong level ('0' or '1') takes precedence over a weak one ('L' or
-- 'H'), so pull-up resistors and open-drain outputs work through the switch. If
-- both sides are already driven when the switch turns on, neither is changed.
--
-- An unknown level on the control input turns the switch off.

entity sn74hc4066_switch is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 12 ns;     -- From A to B, or B to A
    constant t_on: Time := 36 ns;     -- From C high to A or B
    constant t_off: Time := 40 ns);   -- From C low to A or B

  port (
    C : in std_ulogic;                -- active high
    A, B : inout std_logic := 'Z');
end entity sn74hc4066_switch;

architecture behavioral of sn74hc4066_switch is
  type direction_type is (none, A_to_B, B_to_A);

  -- Toggled to look at the pins again, after no longer driving one of them
  signal retry : boolean := false;

  function is_weak(level: std_ulogic) return boolean is
  begin
    return level = 'L' or level = 'H' or level = 'W';
  end function;

  -- Whether one side determines the level of the other
  function overrides(source, target: std_ulogic) return boolean is
  begin
    return source /= 'Z' and
      (target = 'Z' or (is_weak(target) and not is_weak(source)));
  end function;
begin
  process ( A, B, C, retry )
    -- Only the target side is ever driven, so the level of the source side is
    -- always that of the external circuit.
    variable direction : direction_type := none;
    variable delay : Time;
  begin
    if to_x01(C) /= '1' then
      if C'event then
        A <= transport 'Z' after t_off;
        B <= transport 'Z' after t_off;
      end if;

    else
      delay := maximum(0 ns, t_on - C'last_event);

      -- Forget the direction if the switch has been turned off completely.
      if rising_edge(C) and A'driving_value = 'Z' and B'driving_value = 'Z' then
        direction := none;
      end if;

      case direction is
        when none =>
          if overrides(A, B) then
            direction := A_to_B;
            B <= transport A after maximum(delay, t_pd - A'last_event);
          elsif overrides(B, A) then
            direction := B_to_A;
            A <= transport B after maximum(delay, t_pd - B'last_event);
          end if;

        when A_to_B =>
          if A = 'Z' or overrides(B, A) then
            -- A is no longer driven, or something else drives B harder.
            direction := none;
            B <= 'Z';
            retry <= not retry;
          elsif A'event or C'event then
            B <= transport A after maximum(delay, t_pd - A'last_event);
          end if;

        when B_to_A =>
          if B = 'Z' or overrides(A, B) then
            direction := none;
            A <= 'Z';
            retry <= not retry;
          elsif B'event or C'event then
            A <= transport B after maximum(delay, t_pd - B'last_event);
          end if;
      end case;
    end if;
  end process;
end architecture behavioral;

-- SN74HC4066 -----------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

entity sn74hc4066 is
  generic (
    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd: Time := 12 ns;     -- From A to B, or B to A
    constant t_on: Time := 36 ns;     -- From C high to A or B
    constant t_off: Time := 40 ns);   -- From C low to A or B

  port (
    C : in std_ulogic_vector(4 downto 1);               -- active high
    A, B : inout std_logic_vector(4 downto 1) := "ZZZZ");
end entity sn74hc4066;

architecture behavioral of sn74hc4066 is
begin
  switches: for i in C'range generate
    switch: entity work.sn74hc4066_switch(behavioral)
      generic map (
        t_pd => t_pd,
        t_on => t_on,
        t_off => t_off)
      port map (
        C => C(i),
        A => A(i),
        B => B(i));
  end generate;
end architecture behavioral;
