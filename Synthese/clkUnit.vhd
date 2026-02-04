library IEEE;
use IEEE.std_logic_1164.all;

entity clkUnit is
 port (
        clk, reset : in  std_logic;
        enableTX   : out std_logic;
        enableRX   : out std_logic
      );
end clkUnit;

architecture behavorial of clkUnit is

  component diviseurClk is
  -- facteur : ratio entre la fréquence de l'horloge origine à 100 MHz
  --           et celle de l'horloge générée
  --  ex : 100 MHz -> 1Hz : facteur = 100 000 000
  --  ex : 100 MHz -> 1kHz : facteur = 100 000
    generic(facteur : natural);
    port (
        clk   : in std_logic;
        reset : in  std_logic;
        nclk  : out std_logic
       );
end component;

begin

  -- affectation des sorties pour que la simulation et la génération du bitstream aillent jusqu'au bout
  -- À EFFACER
  --enableTX <= '0';
  --enableRX <= '0';


  diviseurTX : diviseurClk GENERIC MAP (160) port map (clk, reset, enableTX);
  diviseurRX : diviseurClk GENERIC MAP (10) port map (clk, reset, enableRX);

end behavorial;
