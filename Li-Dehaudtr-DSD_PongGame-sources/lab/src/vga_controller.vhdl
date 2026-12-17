--=============================================================================
-- @file vga_controller.vhdl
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
-- vga_controller
--
-- @brief This file specifies a VGA controller circuit
--
--=============================================================================

--=============================================================================
-- ENTITY DECLARATION FOR VGA_CONTROLLER
--=============================================================================
entity vga_controller is
  port (
    CLKxCI : in std_logic; -- Note that clock frequency is 75 MHz
    RSTxRI : in std_logic;

    -- Data/color input
    RedxSI   : in std_logic_vector(COLOR_BW - 1 downto 0); 
    GreenxSI : in std_logic_vector(COLOR_BW - 1 downto 0);
    BluexSI  : in std_logic_vector(COLOR_BW - 1 downto 0);

    -- Coordinate output
    XCoordxDO : out unsigned(COORD_BW - 1 downto 0); --Coord_Bw defines 12 bits vector for the screen size
    YCoordxDO : out unsigned(COORD_BW - 1 downto 0);

    -- Timing output
    HSxSO : out std_logic;
    VSxSO : out std_logic;
    
    VSEdgexSO : out std_logic;

    -- Data/color output
    RedxSO   : out std_logic_vector(COLOR_BW - 1 downto 0); -- Color_BW defines 4 bits vector for the color
    GreenxSO : out std_logic_vector(COLOR_BW - 1 downto 0);
    BluexSO  : out std_logic_vector(COLOR_BW - 1 downto 0)
  );
end vga_controller;

--=============================================================================
-- ARCHITECTURE DECLARATION
--=============================================================================
architecture rtl of vga_controller is
--=============================================================================
-- Signal declaration
--=============================================================================  
  signal pixelcountercolumnxDP,pixelcountercolumnxDN: unsigned(COORD_BW - 1 downto 0);
  signal counterlinexDP,counterlinexDN: unsigned(COORD_BW - 1 downto 0);
  signal HSxDP, VSxDP: std_logic;
  signal RedxSN, GreenxSN, BluexSN: std_logic_vector(COLOR_BW - 1 downto 0);
  signal RedxSP, GreenxSP, BluexSP: std_logic_vector(COLOR_BW - 1 downto 0);
  signal VSEdgexD: std_logic;
  signal VXCoordxPD:  unsigned(COORD_BW - 1 downto 0);
  signal VYCoordxPD: unsigned(COORD_BW - 1 downto 0);
--=============================================================================
-- ARCHITECTURE BEGIN
--=============================================================================
begin
--=============================================================================
-- Counter for the pixel column
--============================================================================= 
PROCESS(CLKxCI,RSTxRI)
begin
pixelcountercolumnxDP <= pixelcountercolumnxDN;
    if RSTxRI = '1' then
        pixelcountercolumnxDN <= (others=>'0');
    elsif CLKxCI'event and CLKxCI = '1' then
        if pixelcountercolumnxDP = (HS_DISPLAY + HS_FRONT_PORCH + HS_BACK_PORCH + HS_PULSE - 1) then
            pixelcountercolumnxDN <= (others=>'0');
        else
            pixelcountercolumnxDN <= pixelcountercolumnxDP + 1;
        end if;
    end if;
end process;
--============================================================================= 
-- Counter for the line                                              
--============================================================================= 
PROCESS(CLKxCI,RSTxRI)
begin
counterlinexDP <= counterlinexDN;
    if RSTxRI = '1' then
        counterlinexDN <= (others=>'0');  
    elsif CLKxCI'event and CLKxCI = '1' then
        if counterlinexDP = VS_DISPLAY + VS_FRONT_PORCH + VS_BACK_PORCH + VS_PULSE  then
            counterlinexDN <= (others=>'0');
        elsif pixelcountercolumnxDN = (HS_DISPLAY + HS_FRONT_PORCH + HS_BACK_PORCH + HS_PULSE - 1) then
            counterlinexDN <= counterlinexDP + 1;
        end if;
    end if;
end process;
--============================================================================= 
-- Synchronization signals                                           
--============================================================================= 

HSxDP <= '0' when pixelcountercolumnxDP < HS_PULSE else '1';
VSxDP <= '0' when (counterlinexDP < VS_PULSE or counterlinexDN = 0)  else '1';

--============================================================================= 
-- Color signals                                         
--============================================================================= 

RedxSP <= (others=>'0') when (pixelcountercolumnxDP<HS_PULSE + HS_BACK_PORCH or pixelcountercolumnxDP>HS_DISPLAY+HS_PULSE + HS_BACK_PORCH or counterlinexDP<VS_BACK_PORCH +VS_PULSE or counterlinexDP >VS_DISPLAY + VS_BACK_PORCH +VS_PULSE ) else RedxSN;
GreenxSP <= (others=>'0') when (pixelcountercolumnxDP<HS_PULSE + HS_BACK_PORCH or pixelcountercolumnxDP>HS_DISPLAY+HS_PULSE + HS_BACK_PORCH or counterlinexDP<VS_BACK_PORCH + VS_PULSE or counterlinexDP>VS_DISPLAY + VS_BACK_PORCH +VS_PULSE) else GreenxSN;
BluexSP <= (others=>'0') when (pixelcountercolumnxDP<HS_PULSE + HS_BACK_PORCH or pixelcountercolumnxDP>HS_DISPLAY+HS_PULSE + HS_BACK_PORCH or counterlinexDP<VS_BACK_PORCH + VS_PULSE or counterlinexDP>VS_DISPLAY + VS_BACK_PORCH +VS_PULSE) else BluexSN;

-- Color input
RedxSN <= RedxSI;
GreenxSN <= GreenxSI;
BluexSN <= BluexSI;

--============================================================================= 
-- VSEdgexD declarations                           
--============================================================================= 
PROCESS(CLKxCI,RSTxRI)
begin
    if RSTxRI = '1' then
        VSEdgexD <= '0';
    elsif CLKxCI'event and CLKxCI = '1' then
        if counterlinexDP = 1 and pixelcountercolumnxDP = 1 then
            VSEdgexD <= '1';
        else
            VSEdgexD <= '0';
        end if;
    end if;
end process;

--============================================================================= 
--Coordinates                        
--============================================================================= 

VXCoordxPD <= pixelcountercolumnxDP - TO_UNSIGNED(HS_PULSE + HS_BACK_PORCH, pixelcountercolumnxDP'length) when pixelcountercolumnxDP  > TO_UNSIGNED(HS_PULSE + HS_BACK_PORCH,pixelcountercolumnxDP'length) and  pixelcountercolumnxDP < TO_UNSIGNED(HS_DISPLAY + HS_PULSE + HS_BACK_PORCH, pixelcountercolumnxDP'length) else (others=>'0');

VYCoordxPD <= counterlinexDP - TO_UNSIGNED(VS_PULSE + VS_BACK_PORCH, counterlinexDP'length) when counterlinexDP  > TO_UNSIGNED(VS_PULSE + VS_BACK_PORCH, counterlinexDP'length) and  counterlinexDP < TO_UNSIGNED(VS_DISPLAY + VS_PULSE + VS_BACK_PORCH, counterlinexDP'length) else (others=>'0');
    
    --counterlinexDP<VS_BACK_PORCH +VS_PULSE or counterlinexDP >VS_DISPLAY + VS_BACK_PORCH +VS_PULSE

  


--============================================================================= 
-- Output declarations                                   
--============================================================================= 
RedxSO <= RedxSP;
GreenxSO <= GreenxSP;
BluexSO <= BluexSP;
HSxSO <= HSxDP;
VSxSO <= VSxDP;
YCoordxDO <= VYCoordxPD;
XCoordxDO <= VXCoordxPD;
VSEdgexSO <= VSEdgexD;



--=============================================================================
-- ARCHITECTURE END
--=============================================================================
end rtl;
