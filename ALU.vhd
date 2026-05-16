-- Author: Kaden Downes
-- This describes an Arithmetic Logic Unit entity and corresponding RTL architecture, which is a unit that peforms several different
-- arithmetic functions on an input and gives an output with flags. The unit has a master reset, a master clock, and a clock enable.

library IEEE;
use     IEEE.std_logic_1164.all;
use     IEEE.numeric_std.all;

-------------
entity ALU is
-------------
    generic ( BITS   : natural := 8);                           -- ALU bit width
    port    ( RESET  : in  std_logic;                           -- Active high master reset
              CLOCK  : in  std_logic;                           -- Master clock
              ENABLE : in  std_logic;                           -- Clock enable
              OPCODE : in  std_logic_vector      (3 downto 0);  -- ALU operation
              DIN    : in  std_logic_vector (BITS-1 downto 0);  -- Data input
              ACCUM  : out std_logic_vector (BITS-1 downto 0);  -- accumulator output
              FLAGS  : out std_logic_vector      (3 downto 0)); -- Status flags output (NVCZ)
end ALU;

--------------------------
architecture RTL of ALU is
--------------------------
    type   unsigned_array is array (natural range <>) of unsigned (BITS downto 0);
    signal OP             : unsigned_array         (0 to 15);   -- type and signal to contain all the possible operation results

    signal A_INTERNAL     : unsigned       (BITS-1 downto 0);   -- internal signal for register A/ACCUM
    signal B_INTERNAL     : unsigned       (BITS-1 downto 0);   -- internal signal for register B
    signal FLAGS_INTERNAL : std_logic_vector    (3 downto 0);   -- N, V, C, Z flags respectively

    signal INSTRUCTION    : natural;                            -- integer number for OPCODE instruction
    signal RESULT         : std_logic_vector (BITS downto 0);   -- for selecting operation result and calculating flags
    signal ZERO           : std_logic;                          -- for calculation of zero flag
    signal OVERFLOW       : std_logic;                          -- for calculation of overflow flag
    signal CARRY          : natural;                            -- for using the carry bit of the flags for internal operations
begin
    INSTRUCTION <= To_Integer (unsigned (OPCODE));              -- turn OPCODE into integer 
    RESULT      <= std_logic_vector (OP (INSTRUCTION));         -- select operation result

    ZERO        <= '1' when (To_Integer (unsigned (RESULT)) = 0) else '0';  -- calculate flags
    CARRY       <= 1 when (FLAGS_INTERNAL(1) = '1') else 0;
    OVERFLOW <=     RESULT (BITS-1) when (A_INTERNAL(BITS-1) = '0' and B_INTERNAL(BITS-1) = '0' and INSTRUCTION = 0) else
                not RESULT (BITS-1) when (A_INTERNAL(BITS-1) = '1' and B_INTERNAL(BITS-1) = '1' and INSTRUCTION = 0) else
                    RESULT (BITS-1) when (A_INTERNAL(BITS-1) = '0' and B_INTERNAL(BITS-1) = '1' and INSTRUCTION = 1) else
                not RESULT (BITS-1) when (A_INTERNAL(BITS-1) = '1' and B_INTERNAL(BITS-1) = '0' and INSTRUCTION = 1) else '0';

    OP (0)  <= resize (A_INTERNAL, BITS+1) + resize (    B_INTERNAL, BITS+1) + CARRY;               -- ADD
    OP (1)  <= resize (A_INTERNAL, BITS+1) + resize (not B_INTERNAL, BITS+1) + CARRY;               -- SUB
    OP (2)  <= resize (A_INTERNAL, BITS+1) + 1;                                                     -- INC
    OP (3)  <= resize (A_INTERNAL, BITS+1) - 1;                                                     -- DEC
    OP (4)  <= resize (A_INTERNAL, BITS+1) + resize (not B_INTERNAL, BITS+1) + 1;                   -- CMP (not used for accum output)
    OP (5)  <= A_INTERNAL & FLAGS_INTERNAL(1);                                                      -- SLL
    OP (6)  <= A_INTERNAL(0) & FLAGS_INTERNAL(1) & A_INTERNAL (BITS-1 downto 1);                    -- SRR
    OP (7)  <= A_INTERNAL(0) & FLAGS_INTERNAL(3) & A_INTERNAL (BITS-1 downto 1);                    -- ASR
    OP (8)  <= '0' & unsigned (    std_logic_vector(A_INTERNAL) or  std_logic_vector(B_INTERNAL));  -- OR
    OP (9)  <= '0' & unsigned (    std_logic_vector(A_INTERNAL) and std_logic_vector(B_INTERNAL));  -- AND
    OP (10) <= '0' & unsigned (    std_logic_vector(A_INTERNAL) xor std_logic_vector(B_INTERNAL));  -- XOR
    OP (11) <= '0' & unsigned (not (std_logic_vector(A_INTERNAL)));                                 -- NOT
    OP (12) <= '0' & unsigned (DIN);                                                                -- LDA
    OP (13) <= '0' & unsigned (DIN);                                                                -- LDB
    OP (14) <= (others => '0');                                                                     -- CLC -- there is no calculation for these,
    OP (15) <= (others => '0');                                                                     -- SEC -- they just set the carry flag. placeholder value is used instead

    ------------------------------------------
    FLAG_PROCESS: process (RESET, CLOCK) begin
    ------------------------------------------
        if (RESET = '1') then                       -- all flags are set to zero if reset
            FLAGS_INTERNAL <= "0000";
        elsif (CLOCK'event and CLOCK = '1') then    -- check if clock rising edge
            if (ENABLE = '1') then                  -- if enabled, set flags accordingly
                case INSTRUCTION is
                    when 0  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(2) <= OVERFLOW;        -- V
                               FLAGS_INTERNAL(1) <= RESULT (BITS);   -- C
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 1  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(2) <= OVERFLOW;        -- V
                               FLAGS_INTERNAL(1) <= RESULT (BITS);   -- C
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 2  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(1) <= RESULT (BITS);   -- C
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 3  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(1) <= RESULT (BITS);   -- C
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 4  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(1) <= RESULT (BITS);   -- C
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 5  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(1) <= RESULT (BITS);   -- C
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 6  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(1) <= RESULT (BITS);   -- C
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 7  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(1) <= RESULT (BITS);   -- C
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 8  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 9  => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 10 => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 11 => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 12 => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 13 => FLAGS_INTERNAL(3) <= RESULT (BITS-1); -- N
                               FLAGS_INTERNAL(0) <= ZERO;            -- Z
                    when 14 => FLAGS_INTERNAL(1) <= '0';             -- C = 0
                    when 15 => FLAGS_INTERNAL(1) <= '1';             -- C = 1
                    when others => null;
                end case;
            end if;
        end if;
    end process;

    ----------------------------------------------
    REGISTER_PROCESS: process (RESET, CLOCK) begin
    ----------------------------------------------
        if (RESET = '1') then                                   -- A goes to all zeroes when reset
            A_INTERNAL <= To_Unsigned (0, BITS);
        elsif (CLOCK'event and CLOCK = '1') then                -- check for rising clock edge
            if (ENABLE = '1') then                              -- if enabled, assign values to A/B_INTERNAL if necessary
                case INSTRUCTION is
                    when 0  => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 1  => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 2  => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 3  => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 5  => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 6  => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 7  => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 8  => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 9  => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 10 => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 11 => A_INTERNAL <= unsigned(RESULT (BITS-1 downto 0));
                    when 12 => A_INTERNAL <= unsigned(DIN);
                    when 13 => B_INTERNAL <= unsigned(DIN);
                    when others => null;
                end case;
            end if;
        end if;
    end process;

    ACCUM <= std_logic_vector (A_INTERNAL);                     -- A_INTERNAL always drives accumulator output
 
end architecture;