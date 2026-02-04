library IEEE;
use IEEE.std_logic_1164.all;

entity RxUnit is
  port (
    clk, reset       : in  std_logic;
    enable           : in  std_logic;
    read             : in  std_logic;
    rxd              : in  std_logic;
    data             : out std_logic_vector(7 downto 0);
    Ferr, OErr, DRdy : out std_logic);
end RxUnit;

architecture behavorial of RxUnit is

begin

  -- Architecture minimale pour la synthèse de l'émetteur :
  -- toutes les sorties sont forcées à '0'.
  data <= (others => '0');
  Ferr <= '0';
  OErr <= '0';
  DRdy <= '0';

end behavorial;
