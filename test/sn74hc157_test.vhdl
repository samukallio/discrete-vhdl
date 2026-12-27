library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC157 Test Bench -------------------------------------------------------

entity sn74hc157_test is
end entity sn74hc157_test;

architecture behavior of sn74hc157_test is
  signal SEL, G : std_ulogic;
  signal A, B, Y : std_ulogic_vector(4 downto 1);
begin
  dut: entity work.SN74HC157(behavioral)
    port map (
      SEL => SEL,
      G => G,
      A => A,
      B => B,
      Y => Y);

  process
  begin
    -- Initialize: disabled
    G <= '1';
    SEL <= '0';
    A <= "0101";
    B <= "0011";
    wait for 100 ns;
    assert Y = "0000";

    -- Enable
    G <= '0';
    wait for 22 ns;
    assert Y = "0000";
    wait for 1 ns;
    assert Y = "0101";

    -- Select B
    SEL <= '1';
    wait for 24 ns;
    assert Y = "0101";
    wait for 1 ns;
    assert Y = "0011";

    -- Only the selected input matters
    A <= "1111";
    wait for 100 ns;
    assert Y = "0011";
    B <= "1100";
    wait for 24 ns;
    assert Y = "0011";
    wait for 1 ns;
    assert Y = "1100";

    -- Select A
    SEL <= '0';
    wait for 25 ns;
    assert Y = "1111";
    B <= "0000";
    wait for 100 ns;
    assert Y = "1111";

    -- Disable
    G <= '1';
    wait for 22 ns;
    assert Y = "1111";
    wait for 1 ns;
    assert Y = "0000";
    A <= "1010";
    SEL <= '1';
    wait for 100 ns;
    assert Y = "0000";

    -- Check all combinations of the data inputs
    G <= '0';
    for i in 0 to 255 loop
      A <= std_ulogic_vector(to_unsigned(i mod 16, 4));
      B <= std_ulogic_vector(to_unsigned(i / 16, 4));
      SEL <= '0';
      wait for 25 ns;
      assert Y = A;
      SEL <= '1';
      wait for 25 ns;
      assert Y = B;
    end loop;

    --
    report "SN74HC157 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
