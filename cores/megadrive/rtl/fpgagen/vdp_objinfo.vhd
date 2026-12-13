-- VDP sprite line buffer, 512 x 16, simple dual port, registered read.
-- Same ports as fpgagen's Altera altsyncram wizard (src/vdp_objinfo.vhd). That
-- file is licensed only for Altera devices. One write port, one read port.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity vdp_objinfo is
	port (
		clock     : in  std_logic := '1';
		data      : in  std_logic_vector(15 downto 0);
		rdaddress : in  std_logic_vector(8 downto 0);
		wraddress : in  std_logic_vector(8 downto 0);
		wren      : in  std_logic := '0';
		q         : out std_logic_vector(15 downto 0)
	);
end vdp_objinfo;

architecture rtl of vdp_objinfo is
	type mem_t is array (0 to 511) of std_logic_vector(15 downto 0);
	signal mem : mem_t := (others => (others => '0'));
	attribute ram_style : string;
	attribute ram_style of mem : signal is "block";
begin
	process (clock)
	begin
		if rising_edge(clock) then
			if wren = '1' then
				mem(to_integer(unsigned(wraddress))) <= data;
			end if;
			q <= mem(to_integer(unsigned(rdaddress)));
		end if;
	end process;
end rtl;
