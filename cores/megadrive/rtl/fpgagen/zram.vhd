-- Z80 work RAM, 8192 x 8, registered read, write-first on a write.
-- Same ports as fpgagen's Altera altsyncram wizard (src/zram.vhd). That file is
-- licensed only for Altera devices, so this is a new implementation of the same
-- memory: one write port, the read data appears on the next clock, and a write
-- returns the new byte on q.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity zram is
	port (
		address : in  std_logic_vector(12 downto 0);
		clock   : in  std_logic := '1';
		data    : in  std_logic_vector(7 downto 0);
		wren    : in  std_logic;
		q       : out std_logic_vector(7 downto 0)
	);
end zram;

architecture rtl of zram is
	type mem_t is array (0 to 8191) of std_logic_vector(7 downto 0);
	signal mem : mem_t := (others => (others => '0'));
	attribute ram_style : string;
	attribute ram_style of mem : signal is "block";
begin
	process (clock)
		variable ai : integer range 0 to 8191;
	begin
		if rising_edge(clock) then
			ai := to_integer(unsigned(address));
			if wren = '1' then
				mem(ai) <= data;
				q <= data;
			else
				q <= mem(ai);
			end if;
		end if;
	end process;
end rtl;
