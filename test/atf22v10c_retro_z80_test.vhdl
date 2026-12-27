library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

-- ATF22V10C Test Bench Using Real Logic --------------------------------------
--
-- Loads the two PLDs of the retro-z80 project, video_timing.jed and
-- vram_control.jed, and compares them with their source equations. The files are
-- not part of this repository: CUPL_DIR must be the path of the hardware/cupl
-- directory of https://github.com/samukallio/retro-z80, with a trailing slash.

entity atf22v10c_retro_z80_test is
  generic (
    constant CUPL_DIR: string := "../retro-z80/hardware/cupl/");
end entity atf22v10c_retro_z80_test;

architecture behavior of atf22v10c_retro_z80_test is
  function to_level(b: boolean) return std_ulogic is
  begin
    if b then
      return '1';
    else
      return '0';
    end if;
  end function;

  signal video_CLK, vram_CLK : std_ulogic := '0';
  signal video_I, vram_I : std_ulogic_vector(11 downto 2) := (others => '1');
  signal vram_I13 : std_ulogic := '1';
  signal video_IO, vram_IO : std_logic_vector(23 downto 14);
begin
  video_timing: entity work.ATF22V10C(behavioral)
    generic map (
      JED_FILE => CUPL_DIR & "video_timing.jed")
    port map (
      CLK => video_CLK,
      I => video_I,
      IO => video_IO);

  vram_control: entity work.ATF22V10C(behavioral)
    generic map (
      JED_FILE => CUPL_DIR & "vram_control.jed")
    port map (
      CLK => vram_CLK,
      I => vram_I,
      I13 => vram_I13,
      IO => vram_IO);

  -- video_timing.pld
  process
    variable seed1, seed2 : positive := 1;

    variable v_high : natural range 0 to 63 := 0;     -- registers V8..V3
    variable sync, scan, pixen : boolean := false;

    -- Apply inputs, check the outputs, clock the device, and check again. The
    -- registers use H4567 through the output of pin 23, so the inputs must be
    -- stable for t_PD + t_S before the clock edge.
    -- H is the horizontal position in units of 16 pixels.
    procedure step(h: natural range 0 to 31; v_low: natural range 0 to 7;
                   reset: boolean) is
      variable x, v : natural;
      variable h4567, vsyncs, vsyncl, hsync : boolean;

      procedure check_outputs is
        variable expected : std_ulogic_vector(23 downto 14);
        variable bits : std_ulogic_vector(5 downto 0);
      begin
        bits := std_ulogic_vector(to_unsigned(v_high, 6));
        expected(23) := to_level(not h4567);
        for k in 0 to 4 loop
          expected(22 - k) := bits(k);
        end loop;
        expected(17) := not bits(5);
        expected(16) := to_level(not sync);
        expected(15) := to_level(not scan);
        expected(14) := to_level(pixen);
        assert video_IO = expected
          report "video_timing: outputs are " & to_string(video_IO) &
            ", expected " & to_string(expected)
          severity error;
      end procedure;
    begin
      video_I(6 downto 2) <= std_ulogic_vector(to_unsigned(h, 5));
      video_I(9 downto 7) <= std_ulogic_vector(to_unsigned(v_low, 3));
      video_I(11) <= to_level(not reset);

      x := h * 16;
      v := v_high * 8 + v_low;
      h4567 := h mod 16 = 15;
      vsyncs := h mod 16 = 0;
      vsyncl := not h4567;
      hsync := x <= 16#01F#;

      wait for 15 ns;
      check_outputs;
      wait for 10 ns;

      -- Registered outputs
      case v is
        when 16#000# to 16#10F# => sync := hsync;
        when 16#110# to 16#112# => sync := vsyncs;
        when 16#113# to 16#114# => sync := vsyncl;
        when 16#115# =>
          sync := (x < 256 and vsyncl) or (x >= 256 and vsyncs);
        when 16#116# to 16#117# => sync := vsyncs;
        when 16#118# to 16#137# => sync := hsync;
        when others => sync := false;
      end case;
      scan := v <= 16#0FF# and x >= 16#0A0# and x <= 16#19F#;
      pixen := v <= 16#0FF# and x >= 16#0A0# and x <= 16#1AF#;

      -- Line counter
      if reset or (v = 16#137# and h = 31) then
        v_high := 0;
      elsif h = 31 and v_low = 7 then
        v_high := (v_high + 1) mod 64;
      end if;

      video_CLK <= '1';
      wait for 8 ns;
      check_outputs;
      wait for 12 ns;
      check_outputs;
      video_CLK <= '0';
    end procedure;

    variable r1, r2, r3 : real;
  begin
    wait for 100 ns;

    -- Two complete frames of 312 lines
    for frame in 1 to 2 loop
      for line in 0 to 311 loop
        assert v_high = line / 8;
        for h in 0 to 31 loop
          step(h, line mod 8, false);
        end loop;
      end loop;
    end loop;
    assert v_high = 0;

    -- Random inputs. Half of the steps advance the line counter, so that they
    -- cover all of the states that it can reach.
    for k in 1 to 30000 loop
      uniform(seed1, seed2, r1);
      uniform(seed1, seed2, r2);
      uniform(seed1, seed2, r3);
      if r3 < 0.5 then
        step(31, 7, false);
      else
        step(integer(floor(r1 * 32.0)), integer(floor(r2 * 8.0)), r3 > 0.995);
      end if;
    end loop;

    --
    report "ATF22V10C video_timing tests complete" severity note;
    wait;
  end process;

  -- vram_control.pld
  process
    variable seed1, seed2 : positive := 2;

    variable va : natural range 0 to 31 := 0;         -- registers VA4..VA0
    variable vramoe, vramwe, dataoe : boolean := false;

    procedure step(vram, wr, rd, scan: boolean; h: natural range 0 to 7;
                   a: natural range 0 to 31) is
      variable count : boolean;

      procedure check_outputs is
        variable expected : std_ulogic_vector(23 downto 14);
        variable bits : std_ulogic_vector(4 downto 0);
      begin
        bits := std_ulogic_vector(to_unsigned(va, 5));
        for k in 0 to 4 loop
          expected(23 - k) := bits(k);
        end loop;
        expected(18) := to_level(not vramwe);
        expected(17) := to_level(not vramoe);
        expected(16) := to_level(not dataoe);
        expected(15) := to_level(not scan);
        expected(14) := to_level(count and va = 31);
        assert vram_IO = expected
          report "vram_control: outputs are " & to_string(vram_IO) &
            ", expected " & to_string(expected)
          severity error;
      end procedure;

      variable h_bits : std_ulogic_vector(2 downto 0);
    begin
      h_bits := std_ulogic_vector(to_unsigned(h, 3));
      vram_I(2) <= to_level(not vram);
      vram_I(3) <= to_level(not wr);
      vram_I(4) <= to_level(not rd);
      vram_I(5) <= h_bits(2);
      vram_I(6) <= h_bits(1);
      vram_I13 <= h_bits(0);
      vram_I(11 downto 7) <= std_ulogic_vector(to_unsigned(a, 5));
      vram_IO <= (15 => to_level(not scan), others => 'Z');

      count := not vram and scan and h = 1;

      wait for 15 ns;
      check_outputs;
      wait for 10 ns;

      vramoe := (vram and rd) or (not vram and scan and h = 0);
      vramwe := vram and wr;
      dataoe := vram and (wr or rd);
      if vram then
        va := a;
      elsif count then
        va := (va + 1) mod 32;
      end if;

      vram_CLK <= '1';
      wait for 8 ns;
      vram_CLK <= '0';
      wait for 10 ns;
      check_outputs;
    end procedure;

    variable r1, r2, r3 : real;
    variable control : unsigned(3 downto 0);
  begin
    vram_IO <= (15 => '1', others => 'Z');
    wait for 100 ns;

    -- Scan out four lines of 256 pixels
    for k in 0 to 1023 loop
      step(false, false, false, true, k mod 8, 0);
    end loop;
    assert va = 0;

    -- Random inputs. Half of the steps advance the address counter.
    for k in 1 to 30000 loop
      uniform(seed1, seed2, r1);
      uniform(seed1, seed2, r2);
      uniform(seed1, seed2, r3);
      if r3 < 0.5 then
        step(false, false, false, true, 1, 0);
      else
        control := to_unsigned(integer(floor(r3 * 32.0)) mod 16, 4);
        step(control(3) = '1', control(2) = '1', control(1) = '1',
          control(0) = '1', integer(floor(r1 * 8.0)), integer(floor(r2 * 32.0)));
      end if;
    end loop;

    --
    report "ATF22V10C vram_control tests complete" severity note;
    wait;
  end process;
end architecture behavior;
