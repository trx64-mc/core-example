-- VDP column info, 512 x 7, true dual port, both reads registered.
-- Same ports as fpgagen's Altera altsyncram wizard (src/vdp_colinfo.vhd).
-- Vivado prefers read-first order on each port (UG901); write-first with a
-- shared variable was fine on Quartus but gave torn sprite pixels here.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity vdp_colinfo is
	port (
		address_a : in  std_logic_vector(8 downto 0);
		address_b : in  std_logic_vector(8 downto 0);
		clock     : in  std_logic := '1';
		data_a    : in  std_logic_vector(6 downto 0);
		data_b    : in  std_logic_vector(6 downto 0);
		wren_a    : in  std_logic := '0';
		wren_b    : in  std_logic := '0';
		q_a       : out std_logic_vector(6 downto 0);
		q_b       : out std_logic_vector(6 downto 0)
	);
end vdp_colinfo;

architecture rtl of vdp_colinfo is
	type mem_t is array (0 to 511) of std_logic_vector(6 downto 0);
	shared variable mem : mem_t := (others => (others => '0'));
begin
	process (clock)
	begin
		if rising_edge(clock) then
			q_a <= mem(to_integer(unsigned(address_a)));
			if wren_a = '1' then
				mem(to_integer(unsigned(address_a))) := data_a;
			end if;
		end if;
	end process;

	process (clock)
	begin
		if rising_edge(clock) then
			q_b <= mem(to_integer(unsigned(address_b)));
			if wren_b = '1' then
				mem(to_integer(unsigned(address_b))) := data_b;
			end if;
		end if;
	end process;
end rtl;
