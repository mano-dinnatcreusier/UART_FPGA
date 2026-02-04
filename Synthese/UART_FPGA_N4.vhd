
library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.std_logic_arith.all;
use IEEE.std_logic_unsigned.all;

entity UART_FPGA_N4 is
  port (
  -- ne garder que les ports utiles ?
    -- les 16 switchs
    sw : in std_logic_vector (15 downto 0);
    -- les 5 boutons noirs
    btnC, btnU, btnL, btnR, btnD : in std_logic;
    -- horloge
    mclk : in std_logic;
    -- les 16 leds
    led : out std_logic_vector (15 downto 0);
    -- les anodes pour sélectionner les afficheurs 7 segments à utiliser
    an : out std_logic_vector (7 downto 0);
    -- valeur affichée sur les 7 segments (point décimal compris, segment 7)
    seg : out std_logic_vector (7 downto 0);
    -- ligne série
    RxD : in  std_logic;
    TxD : out std_logic
  );
end UART_FPGA_N4;

architecture synthesis of UART_FPGA_N4 is

  -- rappel du (des) composant(s)
  component UARTunit is
    port (
      clk, reset : in  std_logic;
      cs, rd, wr : in  std_logic;
      RxD        : in  std_logic;
      TxD        : out std_logic;
      IntR, IntT : out std_logic;         
      addr       : in  std_logic_vector(1 downto 0);
      data_in    : in  std_logic_vector(7 downto 0);
      data_out   : out std_logic_vector(7 downto 0));
  end component;

  component echoUnit is
    port (
      clk, reset : in  std_logic;
      cs, rd, wr : out std_logic;
      IntR       : in  std_logic;
      IntT       : in  std_logic;
      addr       : out std_logic_vector(1 downto 0);
      data_in    : in  std_logic_vector(7 downto 0);
      data_out   : out std_logic_vector(7 downto 0));
  end component;

  component diviseurClk is
    generic(facteur : natural);
    port (
      clk, reset : in  std_logic;
      nclk       : out std_logic);
  end component;

  signal rst     : std_logic;
  signal clk155  : std_logic;
  signal cs      : std_logic;
  signal rd      : std_logic;
  signal wr      : std_logic;
  signal addr    : std_logic_vector(1 downto 0);
  signal data_w  : std_logic_vector(7 downto 0);
  signal data_r  : std_logic_vector(7 downto 0);
  signal intR_s  : std_logic;
  signal intT_s  : std_logic;
  signal txd_s   : std_logic;

begin

  -- valeurs des sorties (à modifier)
  rst <= not btnC; -- reset actif bas

  seg <= (others => '1');
  -- aucun afficheur sélectionné
  an(7 downto 0) <= (others => '1');
  -- leds : inversion pour voir l'activité (ligne au repos = led éteinte)
  led(0) <= not RxD;
  led(1) <= not txd_s;
  led(15 downto 2) <= (others => '0');
  TxD <= txd_s;

  -- connexion du (des) composant(s) avec les ports de la carte
  div_clk_uart : diviseurClk
    generic map (facteur => 65) -- 100 MHz / 645 ≈ 155 kHz
    port map (clk => mclk, reset => rst, nclk => clk155);

  u_uart : UARTunit
    port map (clk => clk155, reset => rst,
              cs => cs, rd => rd, wr => wr,
              RxD => RxD, TxD => txd_s,
              IntR => intR_s, IntT => intT_s,
              addr => addr, data_in => data_w, data_out => data_r);

  u_echo : echoUnit
    port map (clk => clk155, reset => rst,
              cs => cs, rd => rd, wr => wr,
              IntR => intR_s, IntT => intT_s,
              addr => addr, data_in => data_r, data_out => data_w);
    
end synthesis;
