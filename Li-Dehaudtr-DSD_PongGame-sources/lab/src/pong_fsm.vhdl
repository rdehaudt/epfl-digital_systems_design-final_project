--=============================================================================
-- @file pong_fsm.vhdl
--=============================================================================
-- Standard library
library ieee;
-- Standard packages
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
-- Packages
library work;
use work.dsd_prj_pkg.all;

--=============================================================================
--
-- pong_fsm
--
-- @brief This file specifies a basic circuit for the pong game. Note that coordinates are counted
-- from the upper left corner of the screen.
--
--=============================================================================

--=============================================================================
-- ENTITY DECLARATION FOR PONG_FSM
--=============================================================================
entity pong_fsm is
  port (
    CLKxCI : in std_logic;
    RSTxRI : in std_logic;

    -- Controls from push buttons
    LeftxSI  : in std_logic;
    RightxSI : in std_logic;

    -- Coordinate from VGA
    VgaXxDI : in unsigned(COORD_BW - 1 downto 0);
    VgaYxDI : in unsigned(COORD_BW - 1 downto 0);

    -- Signals from video interface to synchronize (HIGH for 1 CC, when vertical sync starts)
    VSEdgexSI : in std_logic;

    -- Ball and plate coordinates
    BallXxDO  : out unsigned(COORD_BW - 1 downto 0);
    BallYxDO  : out unsigned(COORD_BW - 1 downto 0);
    PlateXxDO : out unsigned(COORD_BW - 1 downto 0);
    
    -- Falling block
    BlockXxDO      : out unsigned(COORD_BW - 1 downto 0);
    BlockYxDO      : out unsigned(COORD_BW - 1 downto 0);
    BlockActivexSO : out std_logic
  );
end pong_fsm;

--=============================================================================
-- ARCHITECTURE DECLARATION
--=============================================================================
architecture rtl of pong_fsm is
--=============================================================================
-- Signal declaration
--=============================================================================

-- Ball position signal
signal XBallPositionxDN, XBallPositionxDP : unsigned(COORD_BW - 1 downto 0);
signal YBallPositionxDN, YBallPositionxDP : unsigned(COORD_BW - 1 downto 0);

-- Plate position signal 
signal XPlatePositionxDN, XPlatePositionxDP : unsigned(COORD_BW - 1 downto 0);
signal YPlatePositionxDN, YPlatePositionxDP : unsigned(COORD_BW - 1 downto 0);


--Game over signal that determines whether we have lost the game or not
signal GameOverxD : std_logic ;

-- Pong direction signal
signal ydirectionballxDP,ydirectionballxDN: std_logic ;
signal xdirectionballxDP,xdirectionballxDN: std_logic ;


-- Block signals
signal BlockXxDP, BlockXxDN : unsigned(COORD_BW-1 downto 0);
signal BlockYxDP, BlockYxDN : unsigned(COORD_BW-1 downto 0);
signal BlockActivexDP, BlockActivexDN : std_logic;

signal SpawnCntxDP, SpawnCntxDN : unsigned(7 downto 0); -- contador lento

-- Block collision
signal HitBlockxS : std_logic;

-- Block constants 
constant BLOCK_W : natural := 40;
constant BLOCK_H : natural := 12;
constant BLOCK_SPEED : natural := 2;
constant SPAWN_PERIOD : natural := 80; 

signal RandomXxD: unsigned(COORD_BW-1 downto 0);


    --========================= FSM signals ===================================
-- Game mode state machine
type state_type_GameState is (GameOff, GameOn);
signal StateGamexDN, StateGamexDP : state_type_GameState;


-- Ball movement state machine
type Ball_state is (GameOff, GameOn, S1, S2, S3, S4);
signal BallStatexDN, BallStatexDP : Ball_state;

-- Plate movement state machine
type Plate_state is (GameOff, GameOn, MoveRight, MoveLeft );
signal PlateStatexDN, PlateStatexDP : Plate_state;

-- Velocity of the ball
signal BallVelocityXxDP,BallVelocityXxDN: natural;
signal BallVelocityYxDP,BallVelocityYxDN: natural;
    --========================= End FSM signals =============================== 



--=============================================================================
-- ARCHITECTURE BEGIN
--=============================================================================
begin
--============================================================================= 
-- Game State machine, determines in which state of the game we are.       
--=============================================================================
process(CLKxCI,RSTxRI)
begin
    if RSTxRI = '1' then
        StateGamexDP <= GameOff;
    elsif CLKxCI'event and CLKxCI = '1' then
        StateGamexDP <= StateGamexDN;
    end if;
end process;

process(CLKxCI,RSTxRI,StateGamexDP,LeftxSI,RightxSI,GameOverxD)
begin
StateGamexDN <= StateGamexDP;
    case StateGamexDP is
        when GameOff =>
            if LeftxSI = '1' and RightxSI = '1' then
                StateGamexDN <= GameOn;
                end if;
         when GameOn =>
            if GameOverxD = '1' then
                StateGamexDN <= GameOff;
                end if;
                
    end case; 
end process;

--============================================================================= 
-- GameOn state, Ball movement State machine  
--=============================================================================
process(CLKxCI,RSTxRI)
begin
    if RSTxRI = '1' then
        BallStatexDP <= GameOff;
        XBallPositionxDP <= (others=>'0');
        YBallPositionxDP <= (others=>'0');
        ydirectionballxDP <= '0';
        xdirectionballxDP <= '0';
        BallVelocityXxDP <= BALL_STEP_X;
        BallVelocityYxDP <= BALL_STEP_Y;
    elsif CLKxCI'event and CLKxCI = '1' then
        if VSEdgexSI = '1' then
            BallStatexDP <= BallStatexDN;
            XBallPositionxDP <= XBallPositionxDN;
            YBallPositionxDP <= YBallPositionxDN;
            ydirectionballxDP <= ydirectionballxDN;
            xdirectionballxDP <= xdirectionballxDN;
            BallVelocityXxDP <= BallVelocityXxDN;
            BallVelocityYxDP <= BallVelocityYxDN;
        end if;
    end if;
end process;

process(VSEdgexSI,RSTxRI)
begin
BallStatexDN <= BallStatexDP;
ydirectionballxDN <= ydirectionballxDP;
xdirectionballxDN <= xdirectionballxDP;
XBallPositionxDN <= XBallPositionxDP;
YBallPositionxDN <= YBallPositionxDP;
BallVelocityXxDN <= BallVelocityXxDP;
BallVelocityYxDN <= BallVelocityYxDP;
    case BallStatexDP is
        when GameOff =>
        -- Initial values for the X and Y ball position
            XBallPositionxDN <= (others=>'0');
            YBallPositionxDN <= (others=>'0');
            BallVelocityXxDN <= BALL_STEP_X;
            BallVelocityYxDN <= BALL_STEP_Y;
            
            if StateGamexDP = GameOn then
                BallStatexDN <= GameOn;
                -- Starting Ball point
                XBallPositionxDN <= TO_UNSIGNED(HS_FRONT_PORCH + HS_DISPLAY/2,COORD_BW) ;
                YBallPositionxDN <= TO_UNSIGNED(VS_FRONT_PORCH + VS_DISPLAY/2,COORD_BW);
            end if;
        when GameOn =>
                XBallPositionxDN <= XBallPositionxDP;
                YBallPositionxDN <= YBallPositionxDP + TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
            if GameOverxD = '1' or StateGamexDP = GameOff then
                BallStatexDN <= GameOff;
            elsif YPlatePositionxDP < YBallPositionxDP and (XPlatePositionxDP > XBallPositionxDP - TO_UNSIGNED(BALL_WIDTH,COORD_BW) and XPlatePositionxDP - TO_UNSIGNED((PLATE_WIDTH/2),COORD_BW) < XBallPositionxDP) then
                BallStatexDN <= S1;
                ydirectionballxDN <= '1';
                xdirectionballxDN <= '1';
            elsif YPlatePositionxDP < YBallPositionxDP and (XPlatePositionxDP - TO_UNSIGNED(PLATE_WIDTH/2,COORD_BW) > (XBallPositionxDP - 1) and XPlatePositionxDP - TO_UNSIGNED(PLATE_WIDTH,COORD_BW) < XBallPositionxDP) then
                BallStatexDN <= S1;
                ydirectionballxDN <= '1';
                xdirectionballxDN <= '0';
            end if;

        when S1 =>
       -- Ball movement dependent on the direction of the ball
            if ydirectionballxDP = '0' and xdirectionballxDP = '0' then
                YBallPositionxDN <= YBallPositionxDP + TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP - TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '0' and xdirectionballxDP = '1' then
                YBallPositionxDN <= YBallPositionxDP + TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP + TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '1' and xdirectionballxDP = '0' then
                YBallPositionxDN <= YBallPositionxDP - TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP - TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '1' and xdirectionballxDP = '1' then
                YBallPositionxDN <= YBallPositionxDP - TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP + TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            end if;
            
            if GameOverxD = '1' or StateGamexDP = GameOff then
                BallStatexDN <= GameOff;
            elsif XBallPositionxDP < HS_FRONT_PORCH + BALL_WIDTH - 10 then
                BallStatexDN <= S2;
                ydirectionballxDN <= ydirectionballxDP;
                xdirectionballxDN <= not xdirectionballxDP;
            elsif YBallPositionxDP < VS_FRONT_PORCH + BALL_HEIGHT then
                BallStatexDN <= S3;
                ydirectionballxDN <= not ydirectionballxDP;
                xdirectionballxDN <= xdirectionballxDP;
            elsif XBallPositionxDP > HS_FRONT_PORCH + HS_DISPLAY - 20 then
                BallStatexDN <= S4;
                ydirectionballxDN <= ydirectionballxDP;
                xdirectionballxDN <= not xdirectionballxDP;
            end if;
        when S2 =>
       -- Ball movement dependent on the direction of the ball
            if ydirectionballxDP = '0' and xdirectionballxDP = '0' then
                YBallPositionxDN <= YBallPositionxDP + TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP - TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '0' and xdirectionballxDP = '1' then
                YBallPositionxDN <= YBallPositionxDP + TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP + TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '1' and xdirectionballxDP = '0' then
                YBallPositionxDN <= YBallPositionxDP - TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP - TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '1' and xdirectionballxDP = '1' then
                YBallPositionxDN <= YBallPositionxDP - TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP + TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            end if;
            
            if GameOverxD = '1' or StateGamexDP = GameOff then
                BallStatexDN <= GameOff;
            elsif YBallPositionxDP < VS_FRONT_PORCH + BALL_HEIGHT then
                BallStatexDN <= S3;
                ydirectionballxDN <= not ydirectionballxDP;
                xdirectionballxDN <= xdirectionballxDP;
            elsif XBallPositionxDP > HS_FRONT_PORCH + HS_DISPLAY - 20 then
                BallStatexDN <= S4;  
                ydirectionballxDN <= ydirectionballxDP;
                xdirectionballxDN <= not xdirectionballxDP;
            elsif YPlatePositionxDP < YBallPositionxDP and (XPlatePositionxDP > XBallPositionxDP - TO_UNSIGNED(BALL_WIDTH,COORD_BW) and XPlatePositionxDP - TO_UNSIGNED(PLATE_WIDTH,COORD_BW) < XBallPositionxDP) then
                BallStatexDN <= S1;
                ydirectionballxDN <= not ydirectionballxDP;
                xdirectionballxDN <= xdirectionballxDP;
                
                if BallVelocityXxDP < 5 or BallVelocityYxDP < 5 then
                    BallVelocityXxDN <= BallVelocityXxDP + 1;
                    BallVelocityYxDN <= BallVelocityYxDP + 1;
                end if;
            end if; 
        when S3 =>
       -- Ball movement dependent on the direction of the ball
            if ydirectionballxDP = '0' and xdirectionballxDP = '0' then
                YBallPositionxDN <= YBallPositionxDP + TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP - TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '0' and xdirectionballxDP = '1' then
                YBallPositionxDN <= YBallPositionxDP + TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP + TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '1' and xdirectionballxDP = '0' then
                YBallPositionxDN <= YBallPositionxDP - TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP - TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '1' and xdirectionballxDP = '1' then
                YBallPositionxDN <= YBallPositionxDP - TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP + TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            end if;
            
            if GameOverxD = '1' or StateGamexDP = GameOff then
                BallStatexDN <= GameOff;
            elsif YPlatePositionxDP < YBallPositionxDP and (XPlatePositionxDP > XBallPositionxDP - TO_UNSIGNED(BALL_WIDTH,COORD_BW) and XPlatePositionxDP - TO_UNSIGNED(PLATE_WIDTH,COORD_BW) < XBallPositionxDP) then
                BallStatexDN <= S1;
                ydirectionballxDN <= not ydirectionballxDP;
                xdirectionballxDN <= xdirectionballxDP;
                -- Increasing the velocity of the ball
                if BallVelocityXxDP < 5 or BallVelocityYxDP < 5 then
                    BallVelocityXxDN <= BallVelocityXxDP + 1;
                    BallVelocityYxDN <= BallVelocityYxDP + 1;
                end if;
            elsif XBallPositionxDP > HS_FRONT_PORCH + HS_DISPLAY - 20 then
                BallStatexDN <= S4;
                ydirectionballxDN <= ydirectionballxDP;
                xdirectionballxDN <= not xdirectionballxDP;
            elsif XBallPositionxDP < HS_FRONT_PORCH + BALL_WIDTH - 10 then
                BallStatexDN <= S2;
                ydirectionballxDN <= ydirectionballxDP;
                xdirectionballxDN <= not xdirectionballxDP;
            end if; 
        when S4 =>
       -- Ball movement dependent on the direction of the ball
            if ydirectionballxDP = '0' and xdirectionballxDP = '0' then
                YBallPositionxDN <= YBallPositionxDP + TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP - TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '0' and xdirectionballxDP = '1' then
                YBallPositionxDN <= YBallPositionxDP + TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP + TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '1' and xdirectionballxDP = '0' then
                YBallPositionxDN <= YBallPositionxDP - TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP - TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            elsif ydirectionballxDP = '1' and xdirectionballxDP = '1' then
                YBallPositionxDN <= YBallPositionxDP - TO_UNSIGNED(BallVelocityYxDP,COORD_BW);
                XBallPositionxDN <= XBallPositionxDP + TO_UNSIGNED(BallVelocityXxDP,COORD_BW);
            end if;
            
            if GameOverxD = '1' or StateGamexDP = GameOff then
                BallStatexDN <= GameOff;
            elsif YPlatePositionxDP < YBallPositionxDP and (XPlatePositionxDP > XBallPositionxDP - TO_UNSIGNED(BALL_WIDTH,COORD_BW) and XPlatePositionxDP - TO_UNSIGNED(PLATE_WIDTH,COORD_BW) < XBallPositionxDP) then
                BallStatexDN <= S1;
                ydirectionballxDN <= not ydirectionballxDP;
                xdirectionballxDN <= xdirectionballxDP;
                
                -- Increasing the ball velocity
                if BallVelocityXxDP < 5 or BallVelocityYxDP < 5 then
                    BallVelocityXxDN <= BallVelocityXxDP + 1;
                    BallVelocityYxDN <= BallVelocityYxDP + 1;
                end if;
                
            elsif YBallPositionxDP < VS_FRONT_PORCH + BALL_HEIGHT then
                BallStatexDN <= S3;
                ydirectionballxDN <= not ydirectionballxDP;
                xdirectionballxDN <= xdirectionballxDP;
            elsif XBallPositionxDP < HS_FRONT_PORCH + BALL_WIDTH - 10 then
                BallStatexDN <= S2;
                ydirectionballxDN <= ydirectionballxDP;
                xdirectionballxDN <= not xdirectionballxDP;
            end if;   
    end case;
  if HitBlockxS = '1' then
    ydirectionballxDN <= not ydirectionballxDP;
  end if;
end process;

--============================================================================= 
-- Block generation
--=============================================================================
--=============================================================================
-- Block generation (synchronous, updated on VSEdgexSI)
--=============================================================================
process(CLKxCI, RSTxRI)
begin
  if RSTxRI = '1' then
    BlockXxDP      <= (others => '0');
    BlockYxDP      <= (others => '0');
    BlockActivexDP <= '0';
    SpawnCntxDP    <= (others => '0');
  elsif rising_edge(CLKxCI) then
    if VSEdgexSI = '1' then
      BlockXxDP      <= BlockXxDN;
      BlockYxDP      <= BlockYxDN;
      BlockActivexDP <= BlockActivexDN;
      SpawnCntxDP    <= SpawnCntxDN;
    end if;
  end if;
end process;
process(StateGamexDP, BlockXxDP, BlockYxDP, BlockActivexDP, SpawnCntxDP,
        XBallPositionxDP, XPlatePositionxDP, HitBlockxS)
begin
  BlockXxDN      <= BlockXxDP;
  BlockYxDN      <= BlockYxDP;
  BlockActivexDN <= BlockActivexDP;
  SpawnCntxDN    <= SpawnCntxDP;
  
  RandomXxD <= XBallPositionxDP xor XPlatePositionxDP;

  if StateGamexDP = GameOff then
    BlockXxDN      <= (others => '0');
    BlockYxDN      <= (others => '0');
    BlockActivexDN <= '0';
    SpawnCntxDN    <= (others => '0');

  else
    if SpawnCntxDP = to_unsigned(SPAWN_PERIOD, SpawnCntxDP'length) then
      SpawnCntxDN <= (others => '0');
      if BlockActivexDP = '0' then
        BlockActivexDN <= '1';
        BlockXxDN <= RandomXxD;   
        BlockYxDN <= to_unsigned(VS_FRONT_PORCH + 5, COORD_BW);
      end if;

    else
      SpawnCntxDN <= SpawnCntxDP + 1;
    end if;

    if BlockActivexDP = '1' then
      BlockYxDN <= BlockYxDP + to_unsigned(BLOCK_SPEED, COORD_BW);

      if (BlockYxDP > to_unsigned(VS_FRONT_PORCH + VS_DISPLAY, COORD_BW)) or (HitBlockxS = '1') then
        BlockActivexDN <= '0';
      end if;
    end if;

  end if;
end process;

-- Ball with block interaction
HitBlockxS <= '1' when (BlockActivexDP = '1' and
  (XBallPositionxDP + to_unsigned(BALL_WIDTH,  COORD_BW)) > BlockXxDP and
   XBallPositionxDP < (BlockXxDP + to_unsigned(BLOCK_W, COORD_BW)) and
  (YBallPositionxDP + to_unsigned(BALL_HEIGHT, COORD_BW)) > BlockYxDP and
   YBallPositionxDP < (BlockYxDP + to_unsigned(BLOCK_H, COORD_BW)))
else '0';


--============================================================================= 
-- Plate Movement 
--=============================================================================
process(CLKxCI,RSTxRI)
begin
    if RSTxRI = '1' then
        PlateStatexDP <= GameOff;
        XPlatePositionxDP <= (others=>'0');
        YPlatePositionxDP <= (others=>'0');
    elsif CLKxCI'event and CLKxCI = '1' then
        if VSEdgexSI = '1' then
            PlateStatexDP <= PlateStatexDN;
            XPlatePositionxDP <= XPlatePositionxDN;
            YPlatePositionxDP <= YPlatePositionxDN;
        end if;
    end if;
end process;

process(VSEdgexSI,RSTxRI)
begin
PlateStatexDN <= PlateStatexDP;
YPlatePositionxDN <= YPlatePositionxDP;
XPlatePositionxDN <= XPlatePositionxDP;
    case PlateStatexDP is
        when GameOff =>
            XPlatePositionxDN <= (others=>'0');
            YPlatePositionxDN <= (others=>'0');
            if StateGamexDP = GameOn then
                --Starting Point assignment
                XPlatePositionxDN <= TO_UNSIGNED(HS_FRONT_PORCH +(HS_DISPLAY/2)+ PLATE_WIDTH/2,COORD_BW);
                YPlatePositionxDN <= TO_UNSIGNED(VS_FRONT_PORCH +(VS_DISPLAY)- 50,COORD_BW);
                PlateStatexDN <= GameOn;
                end if;
         when GameOn =>
            XPlatePositionxDN <= XPlatePositionxDP;
            if GameOverxD = '1' or StateGamexDP = GameOff then
                PlateStatexDN <= GameOff;
            elsif LeftxSI = '1' and RightxSI = '1' then
                PlateStatexDN <= GameOn;
            elsif LeftxSI = '1' then
                XPlatePositionxDN <= XPlatePositionxDP - TO_UNSIGNED(PLATE_STEP_X,COORD_BW); 
                PlateStatexDN <= MoveLeft;
            elsif RightxSI = '1' then
                XPlatePositionxDN <= XPlatePositionxDP + TO_UNSIGNED(PLATE_STEP_X,COORD_BW);
                PlateStatexDN <= MoveRight;
            end if;
         when MoveLeft =>
         -- Restriction of the plate movement
            if XPlatePositionxDP > HS_FRONT_PORCH + PLATE_WIDTH - 20 then 
                XPlatePositionxDN <= XPlatePositionxDP - TO_UNSIGNED(PLATE_STEP_X,COORD_BW);
            else 
                XPlatePositionxDN <= XPlatePositionxDP;
            end if;
            
            if LeftxSI = '0' then
                PlateStatexDN <= GameOn;
            elsif GameOverxD = '1' then
                PlateStatexDN <= GameOff;
            end if;
         when MoveRight =>
         -- Restriction of the plate movement
            if XPlatePositionxDP < HS_DISPLAY then 
                XPlatePositionxDN <= XPlatePositionxDP + TO_UNSIGNED(PLATE_STEP_X,COORD_BW); 
            else 
                XPlatePositionxDN <= XPlatePositionxDP;
            end if;
            
            if RightxSI = '0' then
                PlateStatexDN <= GameOn;
            elsif GameOverxD = '1' then
                PlateStatexDN <= GameOff;
            end if;                
    end case; 
end process;

--============================================================================= 
-- Ball and plate interaction 
--=============================================================================
-- Ball-Plate interaction
GameOverxD <= '1' when YBallPositionxDN > TO_UNSIGNED(VS_FRONT_PORCH + VS_DISPLAY,COORD_BW) and StateGamexDP = GameOn and PlateStatexDP /= GameOff and BallStatexDP /= GameOff else '0';

--============================================================================= 
-- Output declarations
--=============================================================================
BallXxDO <= XBallPositionxDP;
BallYxDO <= YBallPositionxDP;
PlateXxDO <= XPlatePositionxDP;
BlockXxDO      <= BlockXxDP;
BlockYxDO      <= BlockYxDP;
BlockActivexSO <= BlockActivexDP;
end rtl;
--=============================================================================
-- ARCHITECTURE END
--=============================================================================
