library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- Microchip (Atmel) ATF22V10C-10
-- High-Performance Electrically Erasable Programmable Logic Device
--
-- Works like the ATF22V10C-15 in atf22v10c.vhdl, but with different timing.

entity atf22v10c_10 is
  generic (
    -- Path of the JEDEC file. Simulators generally resolve a relative path
    -- against the directory that the simulation is run from.
    constant JED_FILE: string;

    -- Timing requirements (default: -10 speed grade)
    -- The hold time of all inputs is zero.
    constant t_W: Time := 3 ns;       -- Clock width (CLK H/L)
    constant t_S: Time := 4.5 ns;     -- Input or feedback setup before CLK
    constant t_AW: Time := 8 ns;      -- Asynchronous reset width
    constant t_AR: Time := 6 ns;      -- Asynchronous reset recovery before CLK
    constant t_SP: Time := 6 ns;      -- Synchronous preset setup before CLK
    constant t_SPR: Time := 8 ns;     -- Synchronous preset recovery before CLK

    -- Switching characteristics (default: -10 speed grade)
    constant t_PD: Time := 10 ns;     -- Input or feedback to combinatorial output
    constant t_CO: Time := 6.5 ns;    -- CLK to registered output
    constant t_CF: Time := 2.5 ns;    -- CLK to register feedback
    constant t_EA: Time := 10 ns;     -- Input to output enable
    constant t_ER: Time := 9 ns;      -- Input to output disable
    constant t_AP: Time := 12 ns);    -- Input to asynchronous reset of register

  port (
    -- Vector elements are numbered by DIP pin. Inputs may be left open if the
    -- logic doesn't depend on them.
    CLK : in std_ulogic := 'U';       -- pin 1, also a logic input
    I : in std_ulogic_vector(11 downto 2) := (others => 'U');
    I13 : in std_ulogic := 'U';
    IO : inout std_logic_vector(23 downto 14) := (others => 'Z'));
end entity atf22v10c_10;

architecture behavioral of atf22v10c_10 is
begin
  chip: entity work.atf22v10c(behavioral)
    generic map (
      JED_FILE => JED_FILE,
      t_W => t_W,
      t_S => t_S,
      t_AW => t_AW,
      t_AR => t_AR,
      t_SP => t_SP,
      t_SPR => t_SPR,
      t_PD => t_PD,
      t_CO => t_CO,
      t_CF => t_CF,
      t_EA => t_EA,
      t_ER => t_ER,
      t_AP => t_AP)
    port map (
      CLK => CLK,
      I => I,
      I13 => I13,
      IO => IO);
end architecture behavioral;
