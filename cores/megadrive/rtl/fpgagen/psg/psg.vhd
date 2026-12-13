-- Modified from SMS version in MiST:
-- DAC removed
-- Added clock enable
-- Jose Tejada, 26 Feb 2017

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity psg is
	port (	clk		: in  STD_LOGIC;
			clken	: in  STD_LOGIC;
			timing_clken	: in  STD_LOGIC;
			reset_n	: in  STD_LOGIC := '1';
			WR_n	: in  STD_LOGIC;
			D_in	: in  STD_LOGIC_VECTOR (7 downto 0);
			output	: out STD_LOGIC_VECTOR(5 downto 0));
end entity;

architecture rtl of psg is

	-- SN76489 divides its input clock by 16 before the tone counters.
	signal clk_divide	: unsigned(3 downto 0) := "0000";
	signal en_16		: std_logic;
	signal regn			: std_logic_vector(2 downto 0) := "000";
	signal tone0		: std_logic_vector(9 downto 0):="0000100000";
	signal tone1		: std_logic_vector(9 downto 0):="0000100000";
	signal tone2		: std_logic_vector(9 downto 0):="0000100000";
	signal ctrl3		: std_logic_vector(2 downto 0):="100";
	signal volume0		: std_logic_vector(3 downto 0):="1111";
	signal volume1		: std_logic_vector(3 downto 0):="1111";
	signal volume2		: std_logic_vector(3 downto 0):="1111";
	signal volume3		: std_logic_vector(3 downto 0):="1111";
	signal output0		: std_logic_vector(3 downto 0);
	signal output1		: std_logic_vector(3 downto 0);
	signal output2		: std_logic_vector(3 downto 0);
	signal output3		: std_logic_vector(3 downto 0);

	component psg_tone is
	port (clk	: in  STD_LOGIC;
			clken	: in	STD_LOGIC;
			tone	: in  STD_LOGIC_VECTOR (9 downto 0);
			volume: in  STD_LOGIC_VECTOR (3 downto 0);
			output: out STD_LOGIC_VECTOR (3 downto 0));
	end component;

	component psg_noise is
	port (clk	: in  STD_LOGIC;
			clken	: in	STD_LOGIC;
			style	: in  STD_LOGIC_VECTOR (2 downto 0);
			tone	: in  STD_LOGIC_VECTOR (9 downto 0);
			volume: in  STD_LOGIC_VECTOR (3 downto 0);
			output: out STD_LOGIC_VECTOR (3 downto 0));
	end component;

begin

	t0: psg_tone
	port map (
		clk		=> clk,
		clken		=> en_16,
		tone		=> tone0,
		volume	=> volume0,
		output	=> output0);

	t1: psg_tone
	port map (
		clk		=> clk,
		clken		=> en_16,
		tone		=> tone1,
		volume	=> volume1,
		output	=> output1);

	t2: psg_tone
	port map (
		clk		=> clk,
		clken		=> en_16,
		tone		=> tone2,
		volume	=> volume2,
		output	=> output2);

	t3: psg_noise
	port map(
		clk		=> clk,
		clken		=> en_16,
		style		=> ctrl3,
		tone		=> tone2,
		volume	=> volume3,
		output	=> output3);

	process (clk)
	begin
		if rising_edge(clk) then
			en_16 <= '0';
			if reset_n = '0' then
				clk_divide <= (others => '0');
			elsif timing_clken = '1' then
				if clk_divide = "1111" then
					clk_divide <= (others => '0');
					en_16 <= '1';
				else
					clk_divide <= clk_divide + 1;
				end if;
			end if;
		end if;
	end process;

	-- Writes on the tone clock enable (ZCLK_ENA), after SEL was armed on the
	-- opposite phase — fpgagen's original timing. Also clear all channels on
	-- machine reset; the real PSG lives in the VDP and goes quiet with it.
	-- Without that, attract→title keeps old volumes/periods and the next song
	-- stacks on leftovers.
	process (clk)
	begin
		if rising_edge(clk) then
			if reset_n = '0' then
				regn <= "000";
				tone0 <= "0000100000";
				tone1 <= "0000100000";
				tone2 <= "0000100000";
				ctrl3 <= "100";
				volume0 <= "1111";
				volume1 <= "1111";
				volume2 <= "1111";
				volume3 <= "1111";
			elsif WR_n = '0' and clken = '1' then
				if D_in(7) = '1' then
					case D_in(6 downto 4) is
						when "000" => tone0(3 downto 0) <= D_in(3 downto 0);
						when "010" => tone1(3 downto 0) <= D_in(3 downto 0);
						when "100" => tone2(3 downto 0) <= D_in(3 downto 0);
						when "110" => ctrl3 <= D_in(2 downto 0);
						when "001" => volume0 <= D_in(3 downto 0);
						when "011" => volume1 <= D_in(3 downto 0);
						when "101" => volume2 <= D_in(3 downto 0);
						when "111" => volume3 <= D_in(3 downto 0);
						when others =>
					end case;
					regn <= D_in(6 downto 4);
				else
					case regn is
						when "000" => tone0(9 downto 4) <= D_in(5 downto 0);
						when "010" => tone1(9 downto 4) <= D_in(5 downto 0);
						when "100" => tone2(9 downto 4) <= D_in(5 downto 0);
						when "110" =>
						when "001" => volume0 <= D_in(3 downto 0);
						when "011" => volume1 <= D_in(3 downto 0);
						when "101" => volume2 <= D_in(3 downto 0);
						when "111" => volume3 <= D_in(3 downto 0);
						when others =>
					end case;
				end if;
			end if;
		end if;
	end process;

	output <= std_logic_vector(
		  unsigned("00"&output0)
		+ unsigned("00"&output1)
		+ unsigned("00"&output2)
		+ unsigned("00"&output3)
	);

end rtl;
