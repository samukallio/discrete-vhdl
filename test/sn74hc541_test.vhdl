library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- SN74HC541 Test Bench -------------------------------------------------------

entity sn74hc541_test is
end entity sn74hc541_test;

architecture behavior of sn74hc541_test is
  signal OE1, OE2 : std_ulogic;
  signal A : std_ulogic_vector(7 downto 0);
  signal Y : std_logic_vector(7 downto 0);
begin
  dut: entity work.SN74HC541(behavioral)
    port map (
      OE1 => OE1,
      OE2 => OE2,
      A => A,
      Y => Y);

  process
    -- Enable and then disable the outputs using one enable input, while the
    -- other one is already low.
    procedure check_enable (
      signal OE : out std_ulogic;
      value : std_ulogic_vector(7 downto 0)) is
    begin
      A <= value;
      wait for 100 ns;
      assert Y = "ZZZZZZZZ";

      OE <= '0';
      wait for 29 ns;
      assert Y = "ZZZZZZZZ";
      wait for 1 ns;
      assert Y = value;
      wait for 100 ns;

      OE <= '1';
      wait for 29 ns;
      assert Y = value;
      wait for 1 ns;
      assert Y = "ZZZZZZZZ";
      wait for 100 ns;
    end procedure;
  begin
    -- Initialize
    OE1 <= '1';
    OE2 <= '1';
    A <= "00000000";
    Y <= "ZZZZZZZZ";
    wait for 100 ns;
    assert Y = "ZZZZZZZZ";

    -- One low enable input is not enough
    OE1 <= '0';
    wait for 100 ns;
    assert Y = "ZZZZZZZZ";
    check_enable(OE2, "10100101");
    OE1 <= '1';
    OE2 <= '0';
    wait for 100 ns;
    assert Y = "ZZZZZZZZ";
    check_enable(OE1, "01011010");

    -- Each input controls its own output
    OE1 <= '0';
    wait for 100 ns;
    A <= "00000000";
    wait for 100 ns;
    for i in 0 to 7 loop
      A <= (others => '0');
      A(i) <= '1';
      wait for 22 ns;
      if i = 0 then
        assert Y = "00000000";
      else
        assert Y = std_logic_vector(to_unsigned(2**(i-1), 8));
      end if;
      wait for 1 ns;
      assert Y = std_logic_vector(to_unsigned(2**i, 8));
      wait for 100 ns;
    end loop;

    -- An input change shortly after enabling doesn't show before t_en
    OE1 <= '1';
    wait for 100 ns;
    OE1 <= '0';
    wait for 2 ns;
    A <= "11001100";
    wait for 27 ns;
    assert Y = "ZZZZZZZZ";
    wait for 1 ns;
    assert Y = "11001100";

    -- Another device can drive the bus while the outputs are disabled
    OE1 <= '1';
    OE2 <= '1';
    wait for 100 ns;
    Y <= "01101001";
    wait for 1 ns;
    assert Y = "01101001";

    --
    report "SN74HC541 tests complete" severity note;
    wait;
  end process;
end architecture behavior;
