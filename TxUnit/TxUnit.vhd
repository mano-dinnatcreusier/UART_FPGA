library IEEE;
use IEEE.std_logic_1164.all;

entity TxUnit is
  port (
    clk, reset : in std_logic;
    enable     : in std_logic;
    ld         : in std_logic;
    txd        : out std_logic;
    regE       : out std_logic;
    bufE       : out std_logic;
    data       : in std_logic_vector(7 downto 0));
end TxUnit;

architecture behavorial of TxUnit is

  type state_t is (IDLE, BUFFERED, READY, START, SEND, STOP);

  signal BufferT   : std_logic_vector(7 downto 0) := (others => '0');
  signal RegisterT : std_logic_vector(7 downto 0) := (others => '0');
  signal bit_index : integer range 0 to 7 := 0;

  signal txd_reg  : std_logic := '1';
  signal regE_reg : std_logic := '1';
  signal bufE_reg : std_logic := '1';
  signal state    : state_t := IDLE;

begin

  txd  <= txd_reg;
  regE <= regE_reg;
  bufE <= bufE_reg;

  transmit_fsm : process(clk, reset)
    variable regE_next : std_logic;
    variable bufE_next : std_logic;
    variable txd_next  : std_logic;
    variable bit_next  : integer range 0 to 7;
    variable state_next : state_t;
    variable buffer_next : std_logic_vector(7 downto 0);
  begin
    if reset = '0' then
      txd_reg   <= '1';
      regE_reg  <= '1';
      bufE_reg  <= '1';
      bit_index <= 0;
      state     <= IDLE;
      BufferT   <= (others => '0');
      RegisterT <= (others => '0');
    elsif rising_edge(clk) then
      regE_next  := regE_reg;
      bufE_next  := bufE_reg;
      txd_next   := txd_reg;
      bit_next   := bit_index;
      state_next := state;
      buffer_next := BufferT;

      -- charge du buffer des qu'il est libre
      if ld = '1' and bufE_next = '1' then
        buffer_next := data;
        bufE_next := '0';
      end if;

      case state is
        when IDLE =>
          txd_next  := '1';
          regE_next := '1';
          if bufE_next = '0' then
            state_next := BUFFERED; -- laisse un cycle avec bufE=0 et regE=1 (Sinon le test laisse ld a 1)
          end if;

        when BUFFERED =>
          txd_next  := '1';
          regE_next := '1'; -- registre encore libre
          if bufE_next = '0' then
            RegisterT <= buffer_next;
            bufE_next  := '1';
            regE_next  := '0';
            bit_next   := 0;
            state_next := READY;
          else
            state_next := IDLE;
          end if;

        when READY =>
          txd_next  := '1';    -- ligne au repos tant que start pas lancé
          regE_next := '0';    -- registre occupé
          if enable = '1' then
            txd_next   := '0'; -- bit de start
            state_next := START;
          end if;

        when START =>
          txd_next  := '0';
          regE_next := '0';
          if enable = '1' then
            state_next := SEND;
          end if;

        when SEND =>
          txd_next  := RegisterT(7 - bit_index); -- MSB -> LSB
          regE_next := '0';
          if enable = '1' then
            if bit_index = 7 then
              bit_next   := 0;
              state_next := STOP;
            else
              bit_next := bit_index + 1;
            end if;
          end if;

        when STOP =>
          txd_next  := '1';
          --regE_next := '1';
          --if enable = '1' then
            regE_next := '1';
            if bufE_next = '0' then
              state_next := BUFFERED; -- donne un cycle avant de charger le registre
            else
              state_next := IDLE;
            end if;
          --end if;
      end case;

      BufferT   <= buffer_next;
      txd_reg   <= txd_next;
      regE_reg  <= regE_next;
      bufE_reg  <= bufE_next;
      bit_index <= bit_next;
      state     <= state_next;
    end if;
  end process;

end behavorial;
