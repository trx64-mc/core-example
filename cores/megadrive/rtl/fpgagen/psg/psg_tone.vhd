library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity psg_tone is
    Port (
		clk	: in  STD_LOGIC;
		clken : in	STD_LOGIC;
		tone	: in  STD_LOGIC_VECTOR (9 downto 0);
		volume: in  STD_LOGIC_VECTOR (3 downto 0);
		output: out STD_LOGIC_VECTOR (3 downto 0));
end psg_tone;

architecture rtl of psg_tone is

	signal counter	: unsigned(9 downto 0) := (0=>'1', others=>'0');
	signal v			: std_logic := '0';

begin

	-- Reload on counter=0 (half-period tone+1). With our MCLK/ZCLK chain that
	-- is what tracked FM on the board; the textbook =1 reload ran sharp.
	-- Use a bit-string compare (integer "=" failed to toggle in synth).
	process (clk)
	begin
		if rising_edge(clk) then
			if clken = '1' then
				if counter = "0000000000" then
					v <= not v;
					counter <= unsigned(tone);
				else
					counter <= counter - 1;
				end if;
			end if;
		end if;
	end process;

	-- Attenuation 0 = full, 15 = mute. Mute must contribute 0 or it buries
	-- the other channels in the sum (the old "or volume" made mute a DC 15).
	output <= "0000" when (v = '0' or volume = "1111") else
	          std_logic_vector(to_unsigned(15 - to_integer(unsigned(volume)), 4));
end rtl;
