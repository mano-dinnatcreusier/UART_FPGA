library IEEE;
use IEEE.std_logic_1164.all;

-- ============================================================================
-- Entité : TxUnit
-- Description : Transmetteur UART avec gestion de double tampon (Double Buffering).
--              Permet de charger une nouvelle donnée pendant qu'une autre est
--              en cours de transmission.
-- ============================================================================
entity TxUnit is
  port (
    clk, reset : in std_logic;
    enable     : in std_logic;                      -- Signal de cadencement (Baud Tick)
    ld         : in std_logic;                      -- Load : Ordre de chargement dans le Buffer
    txd        : out std_logic;                     -- Sortie série (Transmission Data)
    regE       : out std_logic;                     -- Flag : Registre de décalage vide
    bufE       : out std_logic;                     -- Flag : Buffer d'entrée vide (Prêt pour LD)
    data       : in std_logic_vector(7 downto 0));  -- Bus de données parallèle
end TxUnit;

architecture behavorial of TxUnit is
  -- Déclaration des états de l'automate de contrôle (FSM)
  type state_t is (IDLE, BUFFERED, READY, START, SEND, STOP);

  -- Signaux internes pour la mémorisation
  -- BufferT   : Tampon d'entrée (Buffer)
  -- RegisterT : Registre de décalage effectif
  signal BufferT   : std_logic_vector(7 downto 0) := (others => '0');
  signal RegisterT : std_logic_vector(7 downto 0) := (others => '0');
  signal bit_index : integer range 0 to 7 := 0;

  -- Registres d'état des sorties 
  signal txd_reg  : std_logic := '1';
  signal regE_reg : std_logic := '1';
  signal bufE_reg : std_logic := '1';
  signal state    : state_t := IDLE;

begin

  -- Assignation continue des sorties physiques
  txd  <= txd_reg;
  regE <= regE_reg;
  bufE <= bufE_reg;

  
  -- Processus unique : Gestion de l'état futur et mise à jour des registres.
  transmit_fsm : process(clk, reset)
    -- Variables temporaires pour la logique combinatoire de transition
    variable regE_next : std_logic;
    variable bufE_next : std_logic;
    variable txd_next  : std_logic;
    variable bit_next  : integer range 0 to 7;
    variable state_next : state_t;
    variable buffer_next : std_logic_vector(7 downto 0);
  begin
    -- Reset Asynchrone (Active Low)
    if reset = '0' then
      txd_reg   <= '1'; -- Ligne au repos à '1'
      regE_reg  <= '1';
      bufE_reg  <= '1';
      bit_index <= 0;
      state     <= IDLE;
      BufferT   <= (others => '0');
      RegisterT <= (others => '0');

    elsif rising_edge(clk) then
      -- 1. Initialisation des variables avec l'état courant (Default values)
      regE_next  := regE_reg;
      bufE_next  := bufE_reg;
      txd_next   := txd_reg;
      bit_next   := bit_index;
      state_next := state;
      buffer_next := BufferT;

      -- 2. Gestion du chargement asynchrone par rapport à la FSM (Double Buffering)
      -- Si le buffer est vide (bufE=1) et qu'on demande un chargement (ld=1),
      -- on capture la donnée immédiatement, quel que soit l'état de la transmission.
      if ld = '1' and bufE_next = '1' then
        buffer_next := data;
        bufE_next := '0'; -- Le buffer est maintenant plein
      end if;

      -- 3. Machine à états finis (FSM) pour la transmission série
      case state is
        when IDLE =>
          txd_next  := '1';
          regE_next := '1';
          -- Si des données sont arrivées dans le buffer, on prépare le transfert
          if bufE_next = '0' then
            state_next := BUFFERED; -- État transitoire pour gérer le flag regE
          end if;

        when BUFFERED =>
          txd_next  := '1';
          regE_next := '1'; -- Le registre de décalage est considéré libre ici
          
          -- Transfert Buffer -> Registre de décalage
          if bufE_next = '0' then
            RegisterT <= buffer_next; -- Chargement du registre de travail
            bufE_next  := '1';        -- Libération du buffer (Prêt pour nouveau LD)
            regE_next  := '0';        -- Le registre de travail est occupé
            bit_next   := 0;
            state_next := READY;
          else
            -- Cas de repli si bufE a été clear 
            state_next := IDLE;
          end if;

        when READY =>
          txd_next  := '1';    -- Ligne au repos
          regE_next := '0';    -- Registre occupé
          -- Attente du top d'horloge Baud Rate (enable)
          if enable = '1' then
            txd_next   := '0'; -- Génération du Start Bit (0 logique)
            state_next := START;
          end if;

        when START =>
          txd_next  := '0'; -- Maintien du Start Bit
          regE_next := '0';
          if enable = '1' then
            state_next := SEND;
          end if;

        when SEND =>
          -- Sérialisation des données
          -- Note : Implémentation MSB First (Bit 7 envoyé en premier quand index=0)
          txd_next  := RegisterT(7 - bit_index); 
          regE_next := '0';
          
          if enable = '1' then
            if bit_index = 7 then
              bit_next   := 0;
              state_next := STOP; -- Fin de l'octet
            else
              bit_next := bit_index + 1;
            end if;
          end if;

        when STOP =>
          txd_next  := '1'; -- Génération du Stop Bit (Retour au repos)
          
          -- Logique de fin de transmission
            regE_next := '1'; -- Le registre de décalage est libéré
            
            -- Optimisation du débit : Si une nouvelle donnée attend déjà dans le Buffer
            if bufE_next = '0' then
              state_next := BUFFERED; -- On enchaîne immédiatement
            else
              state_next := IDLE;     -- Sinon on attend en IDLE
            end if;

      end case;

      -- 4. Mise à jour des registres physiques
      BufferT   <= buffer_next;
      txd_reg   <= txd_next;
      regE_reg  <= regE_next;
      bufE_reg  <= bufE_next;
      bit_index <= bit_next;
      state     <= state_next;
    end if;
  end process;

end behavorial;