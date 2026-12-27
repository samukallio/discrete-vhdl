library ieee;
use ieee.std_logic_1164.all;

-- Texas Instruments SN74HC74 (one half)
-- Dual D-Type Positive-Edge-Triggered Flip-Flops With Clear and Preset

entity sn74hc74_half is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    constant t_w_PRE : Time := 20 ns;       -- Pulse width (PRE low)
    constant t_w_CLR : Time := 20 ns;       -- Pulse width (CLR low)
    constant t_w_CLK : Time := 16 ns;       -- Pulse width (CLK high or low)
    constant t_su_D : Time := 20 ns;        -- Data stable before CLK
    constant t_su_PRE : Time := 5 ns;       -- PRE inactive before CLK
    constant t_su_CLR : Time := 5 ns;       -- CLR inactive before CLK
    constant t_h_D : Time := 0 ns;          -- Hold time after CLK edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_PRE_Q : Time := 46 ns;    -- PRE to Q or !Q
    constant t_pd_CLR_Q : Time := 46 ns;    -- CLR to Q or !Q
    constant t_pd_CLK_Q : Time := 35 ns );  -- CLK to Q or !Q

  port (
    D, CLK, CLR, PRE : in std_ulogic;
    Q : out std_ulogic := '0';
    notQ : out std_ulogic := '1' );
end entity sn74hc74_half;

architecture behavioral of sn74hc74_half is
begin
  process ( CLK, CLR, PRE )
    variable t_pd : Time;
  begin
    -- While CLR or PRE is active, they alone determine the outputs. This also
    -- covers releasing one of them while the other remains active.
    if (CLR'event or PRE'event) and (CLR = '0' or PRE = '0') then
      if CLR'event then
        t_pd := t_pd_CLR_Q;
      else
        t_pd := t_pd_PRE_Q;
      end if;

      Q <= not PRE after t_pd;
      notQ <= not CLR after t_pd;
    end if;

    if CLR = '1' and PRE = '1' and rising_edge(CLK) then
      assert CLR'stable(t_su_CLR)
        report "CLR inactive before clock edge: t_su_CLR = " &
          Time'image(CLR'delayed'last_event) & " < " & Time'image(t_su_CLR)
        severity error;

      assert PRE'stable(t_su_PRE)
        report "PRE inactive before clock edge: t_su_PRE = " &
          Time'image(PRE'delayed'last_event) & " < " & Time'image(t_su_PRE)
        severity error;

      assert D'stable(t_su_D)
        report "D1 stable before clock edge: t_su_D = " &
          Time'image(D'delayed'last_event) & " < " & Time'image(t_su_D)
        severity error;

      if D = '1' then
        Q <= '1' after t_pd_CLK_Q;
        notQ <= '0' after t_pd_CLK_Q;
      else
        Q <= '0' after t_pd_CLK_Q;
        notQ <= '1' after t_pd_CLK_Q;
      end if;
    end if;

    if rising_edge(CLR) then
      assert CLR'delayed'stable(t_w_CLR)
        report "CLR pulse width: t_w_CLR = " &
          Time'image(CLR'delayed'last_event) & " < " & Time'image(t_w_CLR)
        severity error;
    end if;

    if rising_edge(PRE) then
      assert PRE'delayed'stable(t_w_PRE)
        report "PRE pulse width: t_w_PRE = " &
          Time'image(PRE'delayed'last_event) & " < " & Time'image(t_w_PRE)
        severity error;
    end if;

    if CLK'event then
      assert CLK'delayed'stable(t_w_CLK)
        report "CLK pulse width: t_w_CLK = " &
          Time'image(CLK'delayed'last_event) & " < " & Time'image(t_w_CLK)
        severity error;
    end if;
  end process;

  -- Check data hold time after clock edge
  process ( D )
  begin
    assert not (CLK = '1' and CLK'last_value = '0' and CLR = '1' and PRE = '1')
        or CLK'last_event >= t_h_D
      report "data hold after clock edge: t_h_D = " &
        Time'image(CLK'last_event) & " < " & Time'image(t_h_D)
      severity error;
  end process;
end architecture behavioral;

-- SN74HC74 -------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

entity sn74hc74 is
  generic (
    -- Timing requirements (default: VCC = 4.5 V, 25 degrees)
    constant t_w_PRE : Time := 20 ns;       -- Pulse width (PRE low)
    constant t_w_CLR : Time := 20 ns;       -- Pulse width (CLR low)
    constant t_w_CLK : Time := 16 ns;       -- Pulse width (CLK high or low)
    constant t_su_D : Time := 20 ns;        -- Data stable before CLK
    constant t_su_PRE : Time := 5 ns;       -- PRE inactive before CLK
    constant t_su_CLR : Time := 5 ns;       -- CLR inactive before CLK
    constant t_h_D : Time := 0 ns;          -- Hold time after CLK edge

    -- Switching characteristics (default: VCC = 4.5 V, CL = 50 pF, 25 degrees)
    constant t_pd_PRE_Q : Time := 46 ns;    -- PRE to Q or !Q
    constant t_pd_CLR_Q : Time := 46 ns;    -- CLR to Q or !Q
    constant t_pd_CLK_Q : Time := 35 ns );  -- CLK to Q or !Q

  port (
    D1, CLK1, CLR1, PRE1 : in std_ulogic;
    Q1, notQ1 : out std_ulogic;
    D2, CLK2, CLR2, PRE2 : in std_ulogic;
    Q2, notQ2 : out std_ulogic );
end entity sn74hc74;

architecture behavioral of sn74hc74 is
begin
  ff1 : entity work.sn74hc74_half(behavioral)
    generic map (
      t_w_PRE => t_w_PRE,
      t_w_CLR => t_w_CLR,
      t_w_CLK => t_w_CLK,
      t_su_D => t_su_D,
      t_su_PRE => t_su_PRE,
      t_su_CLR => t_su_CLR,
      t_h_D => t_h_D,
      t_pd_PRE_Q => t_pd_PRE_Q,
      t_pd_CLR_Q => t_pd_CLR_Q,
      t_pd_CLK_Q => t_pd_CLK_Q)
    port map (
      CLK => CLK1, CLR => CLR1, PRE => PRE1,
      D => D1, Q => Q1, notQ => notQ1 );

  fff : entity work.sn74hc74_half(behavioral)
    generic map (
      t_w_PRE => t_w_PRE,
      t_w_CLR => t_w_CLR,
      t_w_CLK => t_w_CLK,
      t_su_D => t_su_D,
      t_su_PRE => t_su_PRE,
      t_su_CLR => t_su_CLR,
      t_h_D => t_h_D,
      t_pd_PRE_Q => t_pd_PRE_Q,
      t_pd_CLR_Q => t_pd_CLR_Q,
      t_pd_CLK_Q => t_pd_CLK_Q)
    port map (
      CLK => CLK2, CLR => CLR2, PRE => PRE2,
      D => D2, Q => Q2, notQ => notQ2 );
end architecture behavioral;
