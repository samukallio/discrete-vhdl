library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74AHC Test Bench ---------------------------------------------------------
--
-- The SN74AHC models use the logic of the SN74HC models, which have test
-- benches of their own. This checks the pins and the delays of each of them.

entity sn74ahc_test is
end entity sn74ahc_test;

architecture behavior of sn74ahc_test is
  -- Check that an output changes at the given time from now, and not before
  procedure check(
    name: string;
    signal output: in std_ulogic_vector;
    before, after_delay: std_ulogic_vector;
    delay: Time) is
  begin
    wait for delay - 0.1 ns;
    assert output = before
      report name & ": " & to_string(output) & " before the delay, expected " &
        to_string(before)
      severity error;
    wait for 0.1 ns;
    assert output = after_delay
      report name & ": " & to_string(output) & " after the delay, expected " &
        to_string(after_delay)
      severity error;
    wait for 50 ns;
  end procedure;
begin
  -- Gates with two inputs: 00, 02, 08, 86
  gates: block
    signal A, B, Y00, Y02, Y08, Y86 : std_ulogic_vector(4 downto 1);
  begin
    u00: entity work.SN74AHC00 port map (A => A, B => B, Y => Y00);
    u02: entity work.SN74AHC02 port map (A => A, B => B, Y => Y02);
    u08: entity work.SN74AHC08 port map (A => A, B => B, Y => Y08);
    u86: entity work.SN74AHC86 port map (A => A, B => B, Y => Y86);

    process
    begin
      A <= "0101";
      B <= "0011";
      wait for 50 ns;
      A <= "0011";
      B <= "1111";
      check("AHC00", Y00, "1110", "1100", 7.5 ns);
      A <= "0101";
      B <= "0011";
      wait for 50 ns;
      A <= "1100";
      B <= "0100";
      check("AHC02", Y02, "1000", "0011", 7.5 ns);
      A <= "0101";
      B <= "0011";
      wait for 50 ns;
      A <= "1100";
      B <= "0110";
      check("AHC08", Y08, "0001", "0100", 7.9 ns);
      A <= "0101";
      B <= "0011";
      wait for 50 ns;
      A <= "1100";
      B <= "0101";
      check("AHC86", Y86, "0110", "1001", 8.8 ns);
      report "SN74AHC00, 02, 08, 86 tests complete" severity note;
      wait;
    end process;
  end block;

  inverters: block
    signal A, Y04, Y14 : std_ulogic_vector(6 downto 1);
  begin
    u04: entity work.SN74AHC04 port map (A => A, Y => Y04);
    u14: entity work.SN74AHC14 port map (A => A, Y => Y14);

    process
    begin
      A <= "001011";
      wait for 50 ns;
      A <= "010110";
      check("AHC04", Y04, "110100", "101001", 7.5 ns);
      A <= "001011";
      check("AHC14", Y14, "101001", "110100", 10.6 ns);
      report "SN74AHC04, 14 tests complete" severity note;
      wait;
    end process;
  end block;

  ahc74: block
    -- Flip-flop 1 is bit 1, flip-flop 2 is bit 2
    signal D, CLK, CLR, PRE : std_ulogic_vector(2 downto 1);
    signal outputs : std_ulogic_vector(3 downto 0);   -- Q2, Q1, notQ2, notQ1
  begin
    dut: entity work.SN74AHC74
      port map (
        D1 => D(1), CLK1 => CLK(1), CLR1 => CLR(1), PRE1 => PRE(1),
        Q1 => outputs(2), notQ1 => outputs(0),
        D2 => D(2), CLK2 => CLK(2), CLR2 => CLR(2), PRE2 => PRE(2),
        Q2 => outputs(3), notQ2 => outputs(1));

    process
    begin
      D <= "00";
      CLK <= "00";
      CLR <= "00";
      PRE <= "11";
      wait for 50 ns;
      assert outputs = "0011";
      CLR <= "11";
      wait for 50 ns;
      PRE <= "10";
      check("AHC74 PRE1", outputs, "0011", "0110", 9.7 ns);
      PRE <= "01";
      check("AHC74 PRE2", outputs, "0110", "1100", 9.7 ns);
      PRE <= "11";
      wait for 50 ns;
      CLR <= "10";
      check("AHC74 CLR1", outputs, "1100", "1001", 9.7 ns);
      CLR <= "01";
      check("AHC74 CLR2", outputs, "1001", "0011", 9.7 ns);
      CLR <= "11";
      D <= "01";
      wait for 50 ns;
      CLK <= "11";
      check("AHC74 CLK", outputs, "0011", "0110", 9.3 ns);
      CLK <= "00";
      D <= "10";
      wait for 50 ns;
      CLK <= "10";
      check("AHC74 CLK2", outputs, "0110", "1100", 9.3 ns);
      report "SN74AHC74 tests complete" severity note;
      wait;
    end process;
  end block;

  ahc125: block
    signal OE, A : std_ulogic_vector(4 downto 1);
    signal Y : std_logic_vector(4 downto 1);
  begin
    dut: entity work.SN74AHC125 port map (OE => OE, A => A, Y => Y);

    process
    begin
      OE <= "1111";
      A <= "0011";
      wait for 50 ns;
      OE <= "1010";
      check("AHC125 enable", Y, "ZZZZ", "Z0Z1", 7.1 ns);
      A <= "0110";
      check("AHC125 A", Y, "Z0Z1", "Z1Z0", 7.5 ns);
      OE <= "1111";
      check("AHC125 disable", Y, "Z1Z0", "ZZZZ", 8.8 ns);
      report "SN74AHC125 tests complete" severity note;
      wait;
    end process;
  end block;

  ahc138: block
    signal ABC : unsigned(2 downto 0);
    signal G1, G2A, G2B : std_ulogic;
    signal Y : std_ulogic_vector(7 downto 0);
  begin
    dut: entity work.SN74AHC138
      port map (ABC => ABC, G1 => G1, G2A => G2A, G2B => G2B, Y => Y);

    process
    begin
      ABC <= "001";
      G1 <= '1';
      G2A <= '0';
      G2B <= '0';
      wait for 50 ns;
      ABC <= "110";
      check("AHC138 ABC", Y, "11111101", "10111111", 10.1 ns);
      G1 <= '0';
      check("AHC138 G1", Y, "10111111", "11111111", 10.1 ns);
      G1 <= '1';
      check("AHC138 G1", Y, "11111111", "10111111", 10.1 ns);
      G2A <= '1';
      check("AHC138 G2A", Y, "10111111", "11111111", 10.1 ns);
      G2A <= '0';
      wait for 50 ns;
      G2B <= '1';
      check("AHC138 G2B", Y, "10111111", "11111111", 10.1 ns);
      report "SN74AHC138 tests complete" severity note;
      wait;
    end process;
  end block;

  ahc157: block
    signal SEL, G : std_ulogic;
    signal A, B, Y : std_ulogic_vector(4 downto 1);
  begin
    dut: entity work.SN74AHC157
      port map (SEL => SEL, G => G, A => A, B => B, Y => Y);

    process
    begin
      SEL <= '0';
      G <= '0';
      A <= "0001";
      B <= "0010";
      wait for 50 ns;
      A <= "0100";
      check("AHC157 A", Y, "0001", "0100", 8.4 ns);
      SEL <= '1';
      check("AHC157 SEL", Y, "0100", "0010", 10.1 ns);
      B <= "1000";
      check("AHC157 B", Y, "0010", "1000", 8.4 ns);
      G <= '1';
      check("AHC157 G", Y, "1000", "0000", 10.6 ns);
      report "SN74AHC157 tests complete" severity note;
      wait;
    end process;
  end block;

  ahc164: block
    signal CLK, CLR, A, B : std_ulogic;
    signal Q : std_ulogic_vector(7 downto 0);
  begin
    dut: entity work.SN74AHC164
      port map (CLK => CLK, CLR => CLR, A => A, B => B, Q => Q);

    process
    begin
      CLK <= '0';
      CLR <= '0';
      A <= '1';
      B <= '1';
      wait for 50 ns;
      CLR <= '1';
      wait for 50 ns;
      CLK <= '1';
      check("AHC164 CLK", Q, "00000000", "00000001", 11 ns);
      CLK <= '0';
      B <= '0';
      wait for 50 ns;
      CLK <= '1';
      check("AHC164 CLK", Q, "00000001", "00000010", 11 ns);
      CLR <= '0';
      check("AHC164 CLR", Q, "00000010", "00000000", 9.6 ns);
      report "SN74AHC164 tests complete" severity note;
      wait;
    end process;
  end block;

  ahc165: block
    signal CLK, CLK_INH, SH_LD, SER : std_ulogic;
    signal D : std_ulogic_vector(7 downto 0);
    signal Q : std_ulogic_vector(1 downto 0);
  begin
    dut: entity work.SN74AHC165
      port map (
        CLK => CLK, CLK_INH => CLK_INH, SH_LD => SH_LD, SER => SER, D => D,
        QH => Q(1), notQH => Q(0));

    process
    begin
      CLK <= '0';
      CLK_INH <= '0';
      SH_LD <= '0';
      SER <= '1';
      D <= "00000000";
      wait for 50 ns;
      D <= "10000000";
      check("AHC165 D", Q, "01", "10", 11.1 ns);
      SH_LD <= '1';
      wait for 50 ns;
      CLK <= '1';
      check("AHC165 CLK", Q, "10", "01", 9.4 ns);
      SH_LD <= '0';
      check("AHC165 SH_LD", Q, "01", "10", 11.2 ns);
      SH_LD <= '1';
      CLK <= '0';
      wait for 50 ns;
      CLK_INH <= '1';
      check("AHC165 CLK_INH", Q, "10", "01", 9.4 ns);
      report "SN74AHC165 tests complete" severity note;
      wait;
    end process;
  end block;

  ahc244: block
    signal OE1, OE2 : std_ulogic;
    signal A1, A2 : std_ulogic_vector(3 downto 0);
    signal Y1, Y2 : std_logic_vector(3 downto 0);
  begin
    dut: entity work.SN74AHC244
      port map (OE1 => OE1, OE2 => OE2, A1 => A1, A2 => A2, Y1 => Y1, Y2 => Y2);

    process
    begin
      OE1 <= '1';
      OE2 <= '1';
      A1 <= "0001";
      A2 <= "0010";
      wait for 50 ns;
      OE1 <= '0';
      check("AHC244 enable 1", Y1, "ZZZZ", "0001", 9.3 ns);
      assert Y2 = "ZZZZ";
      OE2 <= '0';
      check("AHC244 enable 2", Y2, "ZZZZ", "0010", 9.3 ns);
      A1 <= "0100";
      check("AHC244 A1", Y1, "0001", "0100", 7.5 ns);
      A2 <= "1000";
      check("AHC244 A2", Y2, "0010", "1000", 7.5 ns);
      OE1 <= '1';
      check("AHC244 disable 1", Y1, "0100", "ZZZZ", 9.2 ns);
      OE2 <= '1';
      check("AHC244 disable 2", Y2, "1000", "ZZZZ", 9.2 ns);
      report "SN74AHC244 tests complete" severity note;
      wait;
    end process;
  end block;

  ahc245: block
    signal OE, DIR : std_ulogic;
    signal A, B : std_logic_vector(7 downto 0);
  begin
    dut: entity work.SN74AHC245 port map (OE => OE, DIR => DIR, A => A, B => B);

    process
    begin
      OE <= '1';
      DIR <= '1';
      A <= X"5A";
      B <= "ZZZZZZZZ";
      wait for 50 ns;
      OE <= '0';
      check("AHC245 enable", B, "ZZZZZZZZ", X"5A", 10.6 ns);
      A <= X"C3";
      check("AHC245 A to B", B, X"5A", X"C3", 7.5 ns);
      OE <= '1';
      check("AHC245 disable", B, X"C3", "ZZZZZZZZ", 9.7 ns);
      A <= "ZZZZZZZZ";
      B <= X"96";
      DIR <= '0';
      wait for 50 ns;
      OE <= '0';
      check("AHC245 enable", A, "ZZZZZZZZ", X"96", 10.6 ns);
      B <= X"69";
      check("AHC245 B to A", A, X"96", X"69", 7.5 ns);
      report "SN74AHC245 tests complete" severity note;
      wait;
    end process;
  end block;

  -- The SN74AHC573 has a test bench of its own.

  ahc574: block
    signal CLK, OE : std_ulogic;
    signal D : std_ulogic_vector(7 downto 0);
    signal Q : std_logic_vector(7 downto 0);
  begin
    dut: entity work.SN74AHC574 port map (CLK => CLK, OE => OE, D => D, Q => Q);

    process
    begin
      CLK <= '0';
      OE <= '1';
      D <= X"5A";
      wait for 50 ns;
      CLK <= '1';
      wait for 50 ns;
      OE <= '0';
      check("AHC574 enable", Q, "ZZZZZZZZ", X"5A", 11 ns);
      CLK <= '0';
      D <= X"C3";
      wait for 50 ns;
      CLK <= '1';
      check("AHC574 CLK", Q, X"5A", X"C3", 10.6 ns);
      OE <= '1';
      check("AHC574 disable", Q, X"C3", "ZZZZZZZZ", 10.1 ns);
      report "SN74AHC574 tests complete" severity note;
      wait;
    end process;
  end block;

  ahc4066: block
    signal C : std_ulogic_vector(4 downto 1);
    signal A, B : std_logic_vector(4 downto 1);
  begin
    dut: entity work.SN74AHC4066 port map (C => C, A => A, B => B);

    process
    begin
      C <= "0000";
      A <= "ZZ01";
      B <= "01ZZ";
      wait for 50 ns;
      C <= "1111";
      check("AHC4066 on", B, "01ZZ", "0101", 12 ns);
      assert A = "0101";
      A(2 downto 1) <= "10";
      check("AHC4066 A to B", B, "0101", "0110", 6 ns);
      B(4 downto 3) <= "10";
      check("AHC4066 B to A", A, "0110", "1010", 6 ns);
      C <= "0000";
      check("AHC4066 off", B, "1010", "10ZZ", 12 ns);
      assert A = "ZZ10";
      report "SN74AHC4066 tests complete" severity note;
      wait;
    end process;
  end block;
end architecture behavior;
