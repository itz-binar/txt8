//+------------------------------------------------------------------+
//|                                                 SignalEngine.mqh |
//|                                    Smart Bot MT5 - Super Scalper |
//|                          Multi-Indicator Signal Generation Engine |
//+------------------------------------------------------------------+
#property copyright "SuperScalper Bot"
#property version   "1.00"

//+------------------------------------------------------------------+
//| Signal Engine Class                                               |
//| Combines multiple indicators for high-probability scalp signals   |
//+------------------------------------------------------------------+
class CSignalEngine
{
private:
   //--- Symbol and timeframe
   string            m_symbol;
   ENUM_TIMEFRAMES   m_timeframe;
   
   //--- Indicator handles
   int               m_hEMA_Fast;
   int               m_hEMA_Slow;
   int               m_hEMA_Trend;
   int               m_hRSI;
   int               m_hBB;
   int               m_hATR;
   int               m_hStoch;
   int               m_hMACD;
   
   //--- Indicator parameters
   int               m_rsiOB;
   int               m_rsiOS;
   
   //--- Indicator buffers
   double            m_emaFast[];
   double            m_emaSlow[];
   double            m_emaTrend[];
   double            m_rsi[];
   double            m_bbUpper[];
   double            m_bbMiddle[];
   double            m_bbLower[];
   double            m_atr[];
   double            m_stochK[];
   double            m_stochD[];
   double            m_macdMain[];
   double            m_macdSignal[];
   
   //--- Internal methods
   bool              RefreshBuffers(int count);
   int               CheckEMACross();
   int               CheckEMATrend();
   int               CheckRSI();
   int               CheckBollinger();
   int               CheckStochastic();
   int               CheckMACD();
   int               CheckPriceAction();
   
public:
                     CSignalEngine();
                    ~CSignalEngine();
   
   bool              Init(string symbol, ENUM_TIMEFRAMES tf,
                         int emaFast, int emaSlow, int emaTrend,
                         int rsiPeriod, int rsiOB, int rsiOS,
                         int bbPeriod, double bbDev,
                         int atrPeriod,
                         int stochK, int stochD, int stochSlowing,
                         int macdFast, int macdSlow, int macdSignal);
   
   int               GetSignal(int &score);
   double            GetATR();
   double            GetEMAFast();
   double            GetEMASlow();
   double            GetEMATrend();
   double            GetRSI();
   double            GetBBUpper();
   double            GetBBLower();
   double            GetBBMiddle();
};

//+------------------------------------------------------------------+
//| Constructor                                                       |
//+------------------------------------------------------------------+
CSignalEngine::CSignalEngine()
{
   m_hEMA_Fast  = INVALID_HANDLE;
   m_hEMA_Slow  = INVALID_HANDLE;
   m_hEMA_Trend = INVALID_HANDLE;
   m_hRSI       = INVALID_HANDLE;
   m_hBB        = INVALID_HANDLE;
   m_hATR       = INVALID_HANDLE;
   m_hStoch     = INVALID_HANDLE;
   m_hMACD      = INVALID_HANDLE;
}

//+------------------------------------------------------------------+
//| Destructor                                                        |
//+------------------------------------------------------------------+
CSignalEngine::~CSignalEngine()
{
   if(m_hEMA_Fast  != INVALID_HANDLE) IndicatorRelease(m_hEMA_Fast);
   if(m_hEMA_Slow  != INVALID_HANDLE) IndicatorRelease(m_hEMA_Slow);
   if(m_hEMA_Trend != INVALID_HANDLE) IndicatorRelease(m_hEMA_Trend);
   if(m_hRSI       != INVALID_HANDLE) IndicatorRelease(m_hRSI);
   if(m_hBB        != INVALID_HANDLE) IndicatorRelease(m_hBB);
   if(m_hATR       != INVALID_HANDLE) IndicatorRelease(m_hATR);
   if(m_hStoch     != INVALID_HANDLE) IndicatorRelease(m_hStoch);
   if(m_hMACD      != INVALID_HANDLE) IndicatorRelease(m_hMACD);
}

//+------------------------------------------------------------------+
//| Initialize all indicators                                         |
//+------------------------------------------------------------------+
bool CSignalEngine::Init(string symbol, ENUM_TIMEFRAMES tf,
                         int emaFast, int emaSlow, int emaTrend,
                         int rsiPeriod, int rsiOB, int rsiOS,
                         int bbPeriod, double bbDev,
                         int atrPeriod,
                         int stochK, int stochD, int stochSlowing,
                         int macdFast, int macdSlow, int macdSignal)
{
   m_symbol    = symbol;
   m_timeframe = tf;
   m_rsiOB     = rsiOB;
   m_rsiOS     = rsiOS;
   
   //--- Create EMA indicators
   m_hEMA_Fast = iMA(m_symbol, m_timeframe, emaFast, 0, MODE_EMA, PRICE_CLOSE);
   if(m_hEMA_Fast == INVALID_HANDLE)
   {
      Print("ERROR: Failed to create Fast EMA indicator");
      return false;
   }
   
   m_hEMA_Slow = iMA(m_symbol, m_timeframe, emaSlow, 0, MODE_EMA, PRICE_CLOSE);
   if(m_hEMA_Slow == INVALID_HANDLE)
   {
      Print("ERROR: Failed to create Slow EMA indicator");
      return false;
   }
   
   m_hEMA_Trend = iMA(m_symbol, m_timeframe, emaTrend, 0, MODE_EMA, PRICE_CLOSE);
   if(m_hEMA_Trend == INVALID_HANDLE)
   {
      Print("ERROR: Failed to create Trend EMA indicator");
      return false;
   }
   
   //--- Create RSI
   m_hRSI = iRSI(m_symbol, m_timeframe, rsiPeriod, PRICE_CLOSE);
   if(m_hRSI == INVALID_HANDLE)
   {
      Print("ERROR: Failed to create RSI indicator");
      return false;
   }
   
   //--- Create Bollinger Bands
   m_hBB = iBands(m_symbol, m_timeframe, bbPeriod, 0, bbDev, PRICE_CLOSE);
   if(m_hBB == INVALID_HANDLE)
   {
      Print("ERROR: Failed to create Bollinger Bands indicator");
      return false;
   }
   
   //--- Create ATR
   m_hATR = iATR(m_symbol, m_timeframe, atrPeriod);
   if(m_hATR == INVALID_HANDLE)
   {
      Print("ERROR: Failed to create ATR indicator");
      return false;
   }
   
   //--- Create Stochastic
   m_hStoch = iStochastic(m_symbol, m_timeframe, stochK, stochD, stochSlowing, MODE_SMA, STO_LOWHIGH);
   if(m_hStoch == INVALID_HANDLE)
   {
      Print("ERROR: Failed to create Stochastic indicator");
      return false;
   }
   
   //--- Create MACD
   m_hMACD = iMACD(m_symbol, m_timeframe, macdFast, macdSlow, macdSignal, PRICE_CLOSE);
   if(m_hMACD == INVALID_HANDLE)
   {
      Print("ERROR: Failed to create MACD indicator");
      return false;
   }
   
   //--- Set arrays as series
   ArraySetAsSeries(m_emaFast, true);
   ArraySetAsSeries(m_emaSlow, true);
   ArraySetAsSeries(m_emaTrend, true);
   ArraySetAsSeries(m_rsi, true);
   ArraySetAsSeries(m_bbUpper, true);
   ArraySetAsSeries(m_bbMiddle, true);
   ArraySetAsSeries(m_bbLower, true);
   ArraySetAsSeries(m_atr, true);
   ArraySetAsSeries(m_stochK, true);
   ArraySetAsSeries(m_stochD, true);
   ArraySetAsSeries(m_macdMain, true);
   ArraySetAsSeries(m_macdSignal, true);
   
   Print("Signal Engine initialized: ", m_symbol, " ", EnumToString(m_timeframe));
   return true;
}

//+------------------------------------------------------------------+
//| Refresh all indicator buffers                                     |
//+------------------------------------------------------------------+
bool CSignalEngine::RefreshBuffers(int count)
{
   if(CopyBuffer(m_hEMA_Fast, 0, 0, count, m_emaFast) < count) return false;
   if(CopyBuffer(m_hEMA_Slow, 0, 0, count, m_emaSlow) < count) return false;
   if(CopyBuffer(m_hEMA_Trend, 0, 0, count, m_emaTrend) < count) return false;
   if(CopyBuffer(m_hRSI, 0, 0, count, m_rsi) < count) return false;
   if(CopyBuffer(m_hBB, 1, 0, count, m_bbUpper) < count) return false;   // Upper band
   if(CopyBuffer(m_hBB, 0, 0, count, m_bbMiddle) < count) return false;  // Middle band
   if(CopyBuffer(m_hBB, 2, 0, count, m_bbLower) < count) return false;   // Lower band
   if(CopyBuffer(m_hATR, 0, 0, count, m_atr) < count) return false;
   if(CopyBuffer(m_hStoch, 0, 0, count, m_stochK) < count) return false; // %K
   if(CopyBuffer(m_hStoch, 1, 0, count, m_stochD) < count) return false; // %D
   if(CopyBuffer(m_hMACD, 0, 0, count, m_macdMain) < count) return false;
   if(CopyBuffer(m_hMACD, 1, 0, count, m_macdSignal) < count) return false;
   
   return true;
}

//+------------------------------------------------------------------+
//| Get composite signal with score                                   |
//| Returns: +1 = BUY, -1 = SELL, 0 = NO SIGNAL                     |
//| Score: absolute value 0-5 (signal strength)                       |
//+------------------------------------------------------------------+
int CSignalEngine::GetSignal(int &score)
{
   score = 0;
   
   if(!RefreshBuffers(5))
   {
      Print("WARNING: Failed to refresh indicator buffers");
      return 0;
   }
   
   int buyScore  = 0;
   int sellScore = 0;
   
   //--- Signal 1: EMA Crossover (weight: 1)
   int emaCross = CheckEMACross();
   if(emaCross > 0) buyScore++;
   else if(emaCross < 0) sellScore++;
   
   //--- Signal 2: EMA Trend Filter (weight: 1)
   int emaTrend = CheckEMATrend();
   if(emaTrend > 0) buyScore++;
   else if(emaTrend < 0) sellScore++;
   
   //--- Signal 3: RSI Condition (weight: 1)
   int rsiSignal = CheckRSI();
   if(rsiSignal > 0) buyScore++;
   else if(rsiSignal < 0) sellScore++;
   
   //--- Signal 4: Bollinger Band Bounce (weight: 1)
   int bbSignal = CheckBollinger();
   if(bbSignal > 0) buyScore++;
   else if(bbSignal < 0) sellScore++;
   
   //--- Signal 5: Stochastic Crossover (weight: 1)
   int stochSignal = CheckStochastic();
   if(stochSignal > 0) buyScore++;
   else if(stochSignal < 0) sellScore++;
   
   //--- Signal 6: MACD Confirmation (bonus)
   int macdSignal = CheckMACD();
   if(macdSignal > 0) buyScore++;
   else if(macdSignal < 0) sellScore++;
   
   //--- Signal 7: Price Action (bonus)
   int paSignal = CheckPriceAction();
   if(paSignal > 0) buyScore++;
   else if(paSignal < 0) sellScore++;
   
   //--- Determine direction (must have clear majority)
   if(buyScore > sellScore && buyScore >= 2)
   {
      score = buyScore;
      return 1;  // BUY
   }
   else if(sellScore > buyScore && sellScore >= 2)
   {
      score = sellScore;
      return -1; // SELL
   }
   
   score = 0;
   return 0; // NO SIGNAL
}

//+------------------------------------------------------------------+
//| Check EMA Crossover                                               |
//| Fast EMA crosses above/below Slow EMA                             |
//+------------------------------------------------------------------+
int CSignalEngine::CheckEMACross()
{
   // Current bar: fast above slow = bullish
   // Previous bar: fast was below slow = crossover just happened
   if(m_emaFast[1] > m_emaSlow[1] && m_emaFast[2] <= m_emaSlow[2])
      return 1;  // Bullish crossover
   
   if(m_emaFast[1] < m_emaSlow[1] && m_emaFast[2] >= m_emaSlow[2])
      return -1; // Bearish crossover
   
   // Also give signal if fast is clearly above/below slow (trend continuation)
   double diff = (m_emaFast[1] - m_emaSlow[1]) / m_atr[1];
   if(diff > 0.3) return 1;
   if(diff < -0.3) return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| Check EMA Trend Direction                                         |
//| Price relative to trend EMA                                       |
//+------------------------------------------------------------------+
int CSignalEngine::CheckEMATrend()
{
   double close = iClose(m_symbol, m_timeframe, 1);
   
   // Price above trend EMA = bullish trend
   if(close > m_emaTrend[1] && m_emaFast[1] > m_emaTrend[1])
      return 1;
   
   // Price below trend EMA = bearish trend
   if(close < m_emaTrend[1] && m_emaFast[1] < m_emaTrend[1])
      return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| Check RSI Conditions                                              |
//| Oversold = buy opportunity, Overbought = sell opportunity          |
//+------------------------------------------------------------------+
int CSignalEngine::CheckRSI()
{
   double rsiCurrent = m_rsi[1];
   double rsiPrev    = m_rsi[2];
   
   // RSI bouncing from oversold zone
   if(rsiPrev < m_rsiOS && rsiCurrent > m_rsiOS)
      return 1;
   
   // RSI bouncing from overbought zone
   if(rsiPrev > m_rsiOB && rsiCurrent < m_rsiOB)
      return -1;
   
   // RSI in neutral bullish zone (40-60 trending up)
   if(rsiCurrent > 40 && rsiCurrent < 60 && rsiCurrent > rsiPrev)
      return 1;
   
   // RSI in neutral bearish zone (40-60 trending down)
   if(rsiCurrent > 40 && rsiCurrent < 60 && rsiCurrent < rsiPrev)
      return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| Check Bollinger Band Bounce                                       |
//| Price touching/bouncing from bands                                 |
//+------------------------------------------------------------------+
int CSignalEngine::CheckBollinger()
{
   double close = iClose(m_symbol, m_timeframe, 1);
   double low   = iLow(m_symbol, m_timeframe, 1);
   double high  = iHigh(m_symbol, m_timeframe, 1);
   
   double bbWidth = m_bbUpper[1] - m_bbLower[1];
   if(bbWidth <= 0) return 0;
   
   // Price touched or went below lower band and closed above it (bounce)
   if(low <= m_bbLower[1] && close > m_bbLower[1])
      return 1;
   
   // Price touched or went above upper band and closed below it (bounce)
   if(high >= m_bbUpper[1] && close < m_bbUpper[1])
      return -1;
   
   // Price near lower band (within 20% of band width)
   double distToLower = close - m_bbLower[1];
   if(distToLower < bbWidth * 0.2 && distToLower > 0)
      return 1;
   
   // Price near upper band
   double distToUpper = m_bbUpper[1] - close;
   if(distToUpper < bbWidth * 0.2 && distToUpper > 0)
      return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| Check Stochastic Crossover                                        |
//| %K crossing %D in oversold/overbought zones                       |
//+------------------------------------------------------------------+
int CSignalEngine::CheckStochastic()
{
   // Bullish: %K crosses above %D in oversold zone
   if(m_stochK[1] > m_stochD[1] && m_stochK[2] <= m_stochD[2] && m_stochK[1] < 30)
      return 1;
   
   // Bearish: %K crosses below %D in overbought zone
   if(m_stochK[1] < m_stochD[1] && m_stochK[2] >= m_stochD[2] && m_stochK[1] > 70)
      return -1;
   
   // Moderate bullish: %K rising from below 20
   if(m_stochK[1] > m_stochK[2] && m_stochK[2] < 20)
      return 1;
   
   // Moderate bearish: %K falling from above 80
   if(m_stochK[1] < m_stochK[2] && m_stochK[2] > 80)
      return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| Check MACD Signal                                                 |
//| MACD line crossing signal line                                     |
//+------------------------------------------------------------------+
int CSignalEngine::CheckMACD()
{
   // Bullish crossover
   if(m_macdMain[1] > m_macdSignal[1] && m_macdMain[2] <= m_macdSignal[2])
      return 1;
   
   // Bearish crossover
   if(m_macdMain[1] < m_macdSignal[1] && m_macdMain[2] >= m_macdSignal[2])
      return -1;
   
   // MACD histogram increasing (momentum building)
   double hist1 = m_macdMain[1] - m_macdSignal[1];
   double hist2 = m_macdMain[2] - m_macdSignal[2];
   
   if(hist1 > 0 && hist1 > hist2) return 1;
   if(hist1 < 0 && hist1 < hist2) return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| Check Price Action Patterns                                       |
//| Candlestick patterns for confirmation                              |
//+------------------------------------------------------------------+
int CSignalEngine::CheckPriceAction()
{
   double open1  = iOpen(m_symbol, m_timeframe, 1);
   double close1 = iClose(m_symbol, m_timeframe, 1);
   double high1  = iHigh(m_symbol, m_timeframe, 1);
   double low1   = iLow(m_symbol, m_timeframe, 1);
   
   double open2  = iOpen(m_symbol, m_timeframe, 2);
   double close2 = iClose(m_symbol, m_timeframe, 2);
   double high2  = iHigh(m_symbol, m_timeframe, 2);
   double low2   = iLow(m_symbol, m_timeframe, 2);
   
   double bodySize1 = MathAbs(close1 - open1);
   double range1    = high1 - low1;
   double bodySize2 = MathAbs(close2 - open2);
   double range2    = high2 - low2;
   
   if(range1 == 0 || range2 == 0) return 0;
   
   //--- Bullish Engulfing
   if(close2 < open2 && close1 > open1 &&  // Previous bearish, current bullish
      close1 > open2 && open1 < close2 &&   // Current body engulfs previous
      bodySize1 > bodySize2)
      return 1;
   
   //--- Bearish Engulfing
   if(close2 > open2 && close1 < open1 &&  // Previous bullish, current bearish
      close1 < open2 && open1 > close2 &&   // Current body engulfs previous
      bodySize1 > bodySize2)
      return -1;
   
   //--- Bullish Pin Bar (Hammer)
   double lowerWick1 = MathMin(open1, close1) - low1;
   double upperWick1 = high1 - MathMax(open1, close1);
   if(lowerWick1 > bodySize1 * 2 && upperWick1 < bodySize1 * 0.5 && bodySize1 > 0)
      return 1;
   
   //--- Bearish Pin Bar (Shooting Star)
   if(upperWick1 > bodySize1 * 2 && lowerWick1 < bodySize1 * 0.5 && bodySize1 > 0)
      return -1;
   
   //--- Strong bullish candle (large body, small wicks)
   if(close1 > open1 && bodySize1 > range1 * 0.7)
      return 1;
   
   //--- Strong bearish candle
   if(close1 < open1 && bodySize1 > range1 * 0.7)
      return -1;
   
   return 0;
}

//+------------------------------------------------------------------+
//| Get current ATR value                                             |
//+------------------------------------------------------------------+
double CSignalEngine::GetATR()
{
   if(ArraySize(m_atr) > 1)
      return m_atr[1];
   
   double atr[];
   ArraySetAsSeries(atr, true);
   if(CopyBuffer(m_hATR, 0, 0, 3, atr) >= 3)
      return atr[1];
   
   return 0;
}

//+------------------------------------------------------------------+
//| Getter methods for indicator values                               |
//+------------------------------------------------------------------+
double CSignalEngine::GetEMAFast()
{
   return (ArraySize(m_emaFast) > 1) ? m_emaFast[1] : 0;
}

double CSignalEngine::GetEMASlow()
{
   return (ArraySize(m_emaSlow) > 1) ? m_emaSlow[1] : 0;
}

double CSignalEngine::GetEMATrend()
{
   return (ArraySize(m_emaTrend) > 1) ? m_emaTrend[1] : 0;
}

double CSignalEngine::GetRSI()
{
   return (ArraySize(m_rsi) > 1) ? m_rsi[1] : 50;
}

double CSignalEngine::GetBBUpper()
{
   return (ArraySize(m_bbUpper) > 1) ? m_bbUpper[1] : 0;
}

double CSignalEngine::GetBBLower()
{
   return (ArraySize(m_bbLower) > 1) ? m_bbLower[1] : 0;
}

double CSignalEngine::GetBBMiddle()
{
   return (ArraySize(m_bbMiddle) > 1) ? m_bbMiddle[1] : 0;
}
//+------------------------------------------------------------------+
