--=============================================================================
-- @file mandelbrot.vhdl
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
-- mandelbrot
--
-- @brief This file specifies a basic circuit for mandelbrot
--
--=============================================================================

--=============================================================================
-- ENTITY DECLARATION FOR MANDELBROT
--=============================================================================
entity mandelbrot is
  port (
    CLKxCI : in std_logic;
    RSTxRI : in std_logic;

    WExSO   : out std_logic;
    XxDO    : out unsigned(COORD_BW - 1 downto 0);
    YxDO    : out unsigned(COORD_BW - 1 downto 0);
    ITERxDO : out unsigned(MEM_DATA_BW - 1 downto 0)
  );
end entity mandelbrot;

--=============================================================================
-- ARCHITECTURE DECLARATION
--=============================================================================
architecture rtl of mandelbrot is

--=============================================================================
-- SIGNAL DECLARATION
--=============================================================================
   
    -- Pixel counters
    signal XpixDP, XpixDN : unsigned(COORD_BW-1 downto 0);
    signal YpixDP, YpixDN : unsigned(COORD_BW-1 downto 0);
    
    -- Complex plane coordinates
    signal CrexDP, CrexDN : signed(N_BITS-1 downto 0);
    signal CimxDP, CimxDN : signed(N_BITS-1 downto 0);
    
    -- Mandelbrot iteration
    signal ZrxDP, ZrxDN : signed(N_BITS-1 downto 0);
    signal ZixDP, ZixDN : signed(N_BITS-1 downto 0);
    
    signal IterxDP, IterxDN : unsigned(MEM_DATA_BW-1 downto 0);
    signal IterWritexDP, IterWritexDN : unsigned(MEM_DATA_BW-1 downto 0);
    signal WExSP, WExSN   : std_logic;
    
    -- Signals for computationnal process
    signal ZrealmultxDI: signed(2*N_BITS - 1 downto 0); -- z_r²
    signal ZrealmultRoundedxDI: signed(N_BITS - 1 downto 0); -- z_r² rounded
    signal ZimagmultxDI: signed(2*N_BITS - 1 downto 0); -- z_i²
    signal ZimagmultRoundedxDI: signed(N_BITS - 1 downto 0); -- z_i² rounded
    signal ZimagrealmultxDI: signed(2*N_BITS - 1 downto 0); -- z_r*z_i
    signal ZimagrealmultRoundedxDI: signed(N_BITS - 1 downto 0); -- z_r*z_i rounded
    
    signal ZrealmultimagmultSumxDI: signed(N_BITS+1 - 1 downto 0); -- |zn|² with 1 more bit : overflow case
    signal ZrealmultimagmultDiffxDI: signed(N_BITS - 1 downto 0); 
    
    -- Divergence condition
    signal DivergenceCondxSI: std_logic; -- |zn|² >= 2²
      
--=============================================================================
-- ARCHITECTURE BEGIN
--=============================================================================
begin
  
  -----------------------------------------------------------------------------
  -- Fixed-point intermediate operations
  -----------------------------------------------------------------------------
  
  -- Multiplication rounding
  ZrealmultxDI  <= ZrxDP * ZrxDP;
  ZrealmultRoundedxDI <= RESIZE(ZrealmultxDI(2*N_BITS-1 downto N_FRAC), N_BITS);
  ZimagmultxDI  <= ZixDP * ZixDP;
  ZimagmultRoundedxDI <= RESIZE(ZimagmultxDI(2*N_BITS-1 downto N_FRAC), N_BITS);
  ZimagrealmultxDI <= ZrxDP * ZixDP;
  ZimagrealmultRoundedxDI <= RESIZE(ZimagrealmultxDI(2*N_BITS-1 downto N_FRAC), N_BITS);
  
  ZrealmultimagmultSumxDI <= resize((ZrealmultRoundedxDI + ZimagmultRoundedxDI), N_BITS+1);
  ZrealmultimagmultDiffxDI <= ZrealmultRoundedxDI - ZimagmultRoundedxDI; -- No need for extra bit : no possible overflow
  
  -----------------------------------------------------------------------------
  -- Divergence condition |z|^2 >= 4 (number 4 represented in Q3.15)
  ----------------------------------------------------------------------------- 
  DivergenceCondxSI <= '1' when
  UNSIGNED(ZrealmultimagmultSumxDI) >= TO_UNSIGNED(ITER_LIM, N_BITS+1)
  else '0';       

  -----------------------------------------------------------------------------
  -- COMBINATORIAL NEXT-STATE LOGIC
  -----------------------------------------------------------------------------                 
 p_calc_mandelbrot : process(
  ZrxDP, ZixDP, IterWritexDP, IterxDP,
  XpixDP, YpixDP, CrexDP, CimxDP,
  DivergenceCondxSI,
  ZrealmultimagmultDiffxDI, ZimagrealmultRoundedxDI)
  begin
  
      ---------------------------------------------------------------------------
      -- DEFAULT ASSIGNMENTS
      ---------------------------------------------------------------------------
      ZrxDN   <= ZrxDP;
      ZixDN   <= ZixDP;
      IterWritexDN <= IterWritexDP;
      IterxDN <= IterxDP;
    
      XpixDN  <= XpixDP;
      YpixDN  <= YpixDP;
      CrexDN  <= CrexDP;
      CimxDN  <= CimxDP;
    
      WExSN  <= '0';
    
    ---------------------------------------------------------------------------
    -- Mandelbrot iteration
    ---------------------------------------------------------------------------  
      if (DivergenceCondxSI = '0' and IterxDP < MAX_ITER) then
        ZrxDN <= ZrealmultimagmultDiffxDI + CrexDP;
        ZixDN <= (ZimagrealmultRoundedxDI sll 1) + CimxDP;
        IterxDN <= IterxDP + 1;
      else
      -------------------------------------------------------------------------
      -- Pixel done ? write enable + next pixel
      -------------------------------------------------------------------------
        ZrxDN   <= CrexDP;
        ZixDN   <= CimxDP;
        IterWritexDN <= IterxDP;
        WExSN <= '1';
        
        IterxDN <= (others => '0');
        
        if (XpixDP = HS_DISPLAY-1 and YpixDP = VS_DISPLAY-1) then -- condition only for the very last pixel
          XpixDN <= XpixDP;
          YpixDN <= YpixDP;
          CrexDN <= CrexDP;
          CimxDN <= CimxDP; 
          
        elsif XpixDP = HS_DISPLAY-1 then -- line has been fulfilled
          XpixDN <= (others => '0');
          YpixDN <= YpixDP + 1;
          CrexDN  <= C_RE_0;
          CimxDN  <= CimxDP + C_IM_INC;
         
        else -- prepare writing of next pixel
          XpixDN <= XpixDP + 1;
          CrexDN  <= CrexDP + C_RE_INC;
        end if;
        
      end if;
    
  end process p_calc_mandelbrot; 
  
  -----------------------------------------------------------------------------
  -- SEQUENTIAL REGISTERS
  ----------------------------------------------------------------------------- 
  p_sync_mandelbrot: process(CLKxCI, RSTxRI)
  begin
  if RSTxRI = '1' then
    -- Pixel position
    XpixDP <= (others => '0');
    YpixDP <= (others => '0');

    -- Complex plane coordinate
    CrexDP <= C_RE_0;
    CimxDP <= C_IM_0;

    -- Mandelbrot iteration state
    ZrxDP   <= C_RE_0;
    ZixDP   <= C_IM_0;
    IterxDP <= (others => '0');
    IterWritexDP <= (others => '0');
    -- Write enable
    WExSP <= '0';

  elsif (CLKxCI'event and CLKxCI = '1') then
    XpixDP <= XpixDN;
    YpixDP <= YpixDN;
    CrexDP  <= CrexDN;
    CimxDP  <= CimxDN;
    ZrxDP   <= ZrxDN;
    ZixDP   <= ZixDN;
    IterWritexDP <= IterWritexDN;
    IterxDP <= IterxDN;
    WExSP  <= WExSN;
    end if;
    
end process p_sync_mandelbrot; 

--=============================================================================
-- INPUT SIGNALS
--=============================================================================       
  
--=============================================================================
-- OUTPUT SIGNALS
--=============================================================================    
WExSO <= WExSP;
XxDO <= XpixDP;
YxDO <= YpixDP;
ITERxDO <= IterWritexDP;    
     
end architecture rtl;
--=============================================================================
-- ARCHITECTURE END
--=============================================================================
