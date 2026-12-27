library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Texas Instruments SN74AHC165
-- 8-Bit Parallel-Load Shift Register
--
-- Works like the SN74HC165, but with different timing.

entity sn74ahc165 is
  generic (
    -- Timing requirements (default: VCC = 5 V +- 0.5 V, 25 degrees)
    constant t_w_SH_LD: Time := 4 ns;     -- Pulse duration (SH_LD L)
    constant t_w_CLK: Time := 5 ns;       -- Pulse duration (CLK H/L)
    constant t_su_SH_LD: Time := 4 ns;    -- SH_LD high before clock edge
    constant t_su_SER: Time := 4 ns;      -- SER setup before clock edge
    constant t_su_INH_L: Time := 3.5 ns;  -- CLK_INH low before CLK rising edge
    constant t_su_INH_H: Time := 3.5 ns;  -- CLK_INH high before CLK rising edge
    constant t_su_D: Time := 5 ns;        -- Data setup before SH_LD rising edge
    constant t_h_SER: Time := 0.5 ns;     -- SER hold after clock edge
    constant t_h_D: Time := 1 ns;         -- Data hold after SH_LD rising edge

    -- Switching characteristics (default: VCC = 5 V +- 0.5 V, CL = 50 pF,
    -- 25 degrees)
    constant t_pd_SH_LD_QH: Time := 11.2 ns;
    constant t_pd_CLK_QH: Time := 9.4 ns;
    constant t_pd_D_QH: Time := 11.1 ns);

  port (
    -- The register is clocked by the rising edge of (CLK or CLK_INH), so
    -- holding either one high inhibits the other.
    CLK, CLK_INH : in std_ulogic;
    SH_LD : in std_ulogic;                    -- high: shift, low: load
    SER : in std_ulogic;
    D : in std_ulogic_vector(7 downto 0);     -- D(0) = A, D(7) = H
    QH, notQH : out std_ulogic);
end entity sn74ahc165;

architecture behavioral of sn74ahc165 is
begin
  chip: entity work.sn74hc165(behavioral)
    generic map (
      t_w_SH_LD => t_w_SH_LD,
      t_w_CLK => t_w_CLK,
      t_su_SH_LD => t_su_SH_LD,
      t_su_SER => t_su_SER,
      t_su_INH_L => t_su_INH_L,
      t_su_INH_H => t_su_INH_H,
      t_su_D => t_su_D,
      t_h_SER => t_h_SER,
      t_h_D => t_h_D,
      t_pd_SH_LD_QH => t_pd_SH_LD_QH,
      t_pd_CLK_QH => t_pd_CLK_QH,
      t_pd_D_QH => t_pd_D_QH)
    port map (
      CLK => CLK,
      CLK_INH => CLK_INH,
      SH_LD => SH_LD,
      SER => SER,
      D => D,
      QH => QH,
      notQH => notQH);
end architecture behavioral;
