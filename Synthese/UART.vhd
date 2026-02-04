library IEEE;
use IEEE.std_logic_1164.all;

entity UARTunit is
  port (
    clk, reset : in  std_logic;
    cs, rd, wr : in  std_logic;
    RxD        : in  std_logic;
    TxD        : out std_logic;
    IntR, IntT : out std_logic;         
    addr       : in  std_logic_vector(1 downto 0);
    data_in    : in  std_logic_vector(7 downto 0);
    data_out   : out std_logic_vector(7 downto 0));
end UARTunit;


architecture UARTunit_arch of UARTunit is

  -- a completer avec l'interface des differents composants
  -- de l'UART

  component TxUnit is
    port (
      clk, reset : in  std_logic;
      enable     : in  std_logic;
      ld         : in  std_logic;
      txd        : out std_logic;
      regE       : out std_logic;
      bufE       : out std_logic;
      data       : in  std_logic_vector(7 downto 0));
  end component;

  component RxUnit is
    port (
      clk, reset : in  std_logic;
      enable     : in  std_logic;
      read       : in  std_logic;
      rxd        : in  std_logic;
      data       : out std_logic_vector(7 downto 0);
      Ferr, OErr : out std_logic;
      DRdy       : out std_logic);
  end component;

  component ctrlUnit is
    port (
      clk, reset       : in  std_logic;
      rd, cs           : in  std_logic;
      DRdy, FErr, OErr : in  std_logic;
      BufE, RegE       : in  std_logic;
      IntR             : out std_logic;
      IntT             : out std_logic;
      ctrlReg          : out std_logic_vector(7 downto 0));
  end component;

  component clkUnit is
    port (
      clk, reset : in  std_logic;
      enableTX   : out std_logic;
      enableRX   : out std_logic);
  end component;

  signal lecture, ecriture : std_logic;
  signal donnees_recues : std_logic_vector(7 downto 0);
  signal registre_controle : std_logic_vector(7 downto 0);

  -- a completer par les signaux internes manquants
  signal enable_tx, enable_rx : std_logic;
  signal ld_tx, rd_rx         : std_logic;
  signal regE_sig, bufE_sig   : std_logic;
  signal Ferr_sig, OErr_sig   : std_logic;
  signal DRdy_sig             : std_logic;

  begin  -- UARTunit_arch

    lecture <= '1' when cs = '0' and rd = '0' else '0';
    ecriture <= '1' when cs = '0' and wr = '0' else '0';
    data_out <= donnees_recues when lecture = '1' and addr = "00"
                else registre_controle when lecture = '1' and addr = "01"
                else "00000000";

    ld_tx  <= '1' when cs = '0' and wr = '0' else '0';
    rd_rx  <= '1' when cs = '0' and rd = '0' and addr = "00" else '0';
  
    -- a completer par la connexion des differents composants
    horloges_uart : clkUnit
      port map (clk => clk, reset => reset,
                enableTX => enable_tx, enableRX => enable_rx);

    emetteur : TxUnit
      port map (clk => clk, reset => reset, enable => enable_tx, ld => ld_tx,
                txd => TxD, regE => regE_sig, bufE => bufE_sig, data => data_in);

    recepteur : RxUnit
      port map (clk => clk, reset => reset, enable => enable_rx, read => rd_rx,
                rxd => RxD, data => donnees_recues,
                Ferr => Ferr_sig, OErr => OErr_sig, DRdy => DRdy_sig);

    controle : ctrlUnit
      port map (clk => clk, reset => reset, rd => rd, cs => cs,
                DRdy => DRdy_sig, FErr => Ferr_sig, OErr => OErr_sig,
                BufE => bufE_sig, RegE => regE_sig,
                IntR => IntR, IntT => IntT, ctrlReg => registre_controle);

  end UARTunit_arch;
