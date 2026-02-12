//+------------------------------------------------------------------+
//|                                                 SuperScalper.mq5 |
//|                                    Smart Bot MT5 - Super Scalper |
//|                                         Multi-Signal Scalping EA |
//+------------------------------------------------------------------+
#property copyright   "SuperScalper Bot"
#property link        ""
#property version     "1.00"
#property description "Smart MT5 Super Scalping Expert Advisor"
#property description "Uses multiple indicators for high-probability scalp entries"
#property description "Built-in risk management, trailing stop, and break-even"

//--- Include files
#include "../Include/SuperScalper/SignalEngine.mqh"
#include "../Include/SuperScalper/MoneyManager.mqh"
#include "../Include/SuperScalper/TradeManager.mqh"

//+------------------------------------------------------------------+
//| INPUT PARAMETERS                                                  |
//+------------------------------------------------------------------+

//--- General Settings
input string   InpSeparator1     = "===== GENERAL SETTINGS =====";  // ─── General ───
input int      InpMagicNumber    = 202602;        // Magic Number
input string   InpTradeComment   = "SuperScalp";  // Trade Comment
input int      InpMaxSpread      = 20;            // Max Spread (points)
input bool     InpTradeOnNewBar  = true;          // Trade Only on New Bar

//--- Session Filter
input string   InpSeparator2     = "===== SESSION FILTER =====";    // ─── Session ───
input bool     InpUseSessionFilter = true;        // Use Session Filter
input int      InpSessionStartHour = 2;           // Session Start Hour (Server Time)
input int      InpSessionEndHour   = 21;          // Session End Hour (Server Time)
input bool     InpAvoidNews       = true;         // Avoid Trading Around News (±30min)

//--- Signal Settings
input string   InpSeparator3     = "===== SIGNAL SETTINGS =====";   // ─── Signals ───
input ENUM_TIMEFRAMES InpTimeframe = PERIOD_M1;   // Scalping Timeframe
input int      InpEMA_Fast       = 8;             // Fast EMA Period
input int      InpEMA_Slow       = 21;            // Slow EMA Period
input int      InpEMA_Trend      = 50;            // Trend EMA Period
input int      InpRSI_Period     = 7;             // RSI Period
input int      InpRSI_OB        = 75;             // RSI Overbought Level
input int      InpRSI_OS        = 25;             // RSI Oversold Level
input int      InpBB_Period      = 20;            // Bollinger Bands Period
input double   InpBB_Deviation   = 2.0;           // Bollinger Bands Deviation
input int      InpATR_Period     = 14;            // ATR Period
input int      InpStoch_K        = 5;             // Stochastic %K Period
input int      InpStoch_D        = 3;             // Stochastic %D Period
input int      InpStoch_Slowing  = 3;             // Stochastic Slowing
input int      InpMACD_Fast      = 12;            // MACD Fast Period
input int      InpMACD_Slow      = 26;            // MACD Slow Period
input int      InpMACD_Signal    = 9;             // MACD Signal Period
input int      InpMinSignalScore = 3;             // Min Signal Score to Trade (1-5)

//--- Risk Management
input string   InpSeparator4     = "===== RISK MANAGEMENT =====";   // ─── Risk ───
input double   InpRiskPercent    = 1.0;           // Risk Per Trade (%)
input double   InpFixedLot       = 0.0;           // Fixed Lot (0=use risk%)
input double   InpMaxLot         = 10.0;          // Maximum Lot Size
input double   InpMinLot         = 0.01;          // Minimum Lot Size
input int      InpMaxOpenTrades  = 3;             // Max Open Trades
input double   InpMaxDailyLoss   = 3.0;           // Max Daily Loss (%)
input double   InpDailyProfitTarget = 2.0;        // Daily Profit Target (%) [0=off]

//--- Stop Loss & Take Profit
input string   InpSeparator5     = "===== SL/TP SETTINGS =====";    // ─── SL/TP ───
input int      InpSL_Points      = 0;             // Fixed SL (points) [0=ATR-based]
input int      InpTP_Points      = 0;             // Fixed TP (points) [0=ATR-based]
input double   InpATR_SL_Multi   = 1.5;           // ATR SL Multiplier
input double   InpATR_TP_Multi   = 2.0;           // ATR TP Multiplier
input double   InpRiskReward     = 1.5;           // Min Risk:Reward Ratio

//--- Trailing Stop & Break-Even
input string   InpSeparator6     = "===== TRAILING/BE =====";       // ─── Trail/BE ───
input bool     InpUseTrailing    = true;           // Use Trailing Stop
input int      InpTrailStart     = 15;             // Trailing Start (points profit)
input int      InpTrailStep      = 5;              // Trailing Step (points)
input bool     InpUseBreakEven   = true;           // Use Break-Even
input int      InpBE_Start       = 10;             // Break-Even Start (points profit)
input int      InpBE_Offset      = 2;              // Break-Even Offset (points)

//--- Partial Close
input string   InpSeparator7     = "===== PARTIAL CLOSE =====";     // ─── Partial ───
input bool     InpUsePartialClose = true;          // Use Partial Close
input double   InpPartialPercent  = 50.0;          // Partial Close % of Position
input int      InpPartialStart    = 20;            // Partial Close at (points profit)

//+------------------------------------------------------------------+
//| GLOBAL VARIABLES                                                  |
//+------------------------------------------------------------------+
CSignalEngine  *g_SignalEngine;
CMoneyManager  *g_MoneyManager;
CTradeManager  *g_TradeManager;

datetime        g_lastBarTime = 0;
int             g_totalTrades = 0;
double          g_dailyPL     = 0;
double          g_startBalance = 0;
bool            g_dailyLimitHit = false;
bool            g_dailyTargetHit = false;

//+------------------------------------------------------------------+
//| Expert initialization function                                    |
//+------------------------------------------------------------------+
int OnInit()
{
   //--- Validate inputs
   if(InpMagicNumber <= 0)
   {
      Print("ERROR: Magic Number must be positive");
      return(INIT_PARAMETERS_INCORRECT);
   }
   
   if(InpMinSignalScore < 1 || InpMinSignalScore > 5)
   {
      Print("ERROR: Min Signal Score must be between 1 and 5");
      return(INIT_PARAMETERS_INCORRECT);
   }
   
   //--- Create signal engine
   g_SignalEngine = new CSignalEngine();
   if(!g_SignalEngine.Init(
      _Symbol, InpTimeframe,
      InpEMA_Fast, InpEMA_Slow, InpEMA_Trend,
      InpRSI_Period, InpRSI_OB, InpRSI_OS,
      InpBB_Period, InpBB_Deviation,
      InpATR_Period,
      InpStoch_K, InpStoch_D, InpStoch_Slowing,
      InpMACD_Fast, InpMACD_Slow, InpMACD_Signal))
   {
      Print("ERROR: Failed to initialize Signal Engine");
      return(INIT_FAILED);
   }
   
   //--- Create money manager
   g_MoneyManager = new CMoneyManager();
   g_MoneyManager.Init(
      InpRiskPercent, InpFixedLot, InpMaxLot, InpMinLot,
      InpMaxDailyLoss, InpDailyProfitTarget);
   
   //--- Create trade manager
   g_TradeManager = new CTradeManager();
   g_TradeManager.Init(
      InpMagicNumber, InpTradeComment, InpMaxSpread,
      InpSL_Points, InpTP_Points,
      InpATR_SL_Multi, InpATR_TP_Multi, InpRiskReward,
      InpUseTrailing, InpTrailStart, InpTrailStep,
      InpUseBreakEven, InpBE_Start, InpBE_Offset,
      InpUsePartialClose, InpPartialPercent, InpPartialStart,
      InpMaxOpenTrades);
   
   //--- Initialize daily tracking
   g_startBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   g_dailyPL = 0;
   g_dailyLimitHit = false;
   g_dailyTargetHit = false;
   
   //--- Chart display
   Comment(StringFormat("SuperScalper v1.0 | Magic: %d | Risk: %.1f%%", 
           InpMagicNumber, InpRiskPercent));
   
   Print("SuperScalper EA initialized successfully");
   Print("Symbol: ", _Symbol, " | Timeframe: ", EnumToString(InpTimeframe));
   Print("Risk: ", InpRiskPercent, "% | Max Trades: ", InpMaxOpenTrades);
   
   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                  |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   //--- Clean up
   if(g_SignalEngine != NULL)  { delete g_SignalEngine;  g_SignalEngine = NULL; }
   if(g_MoneyManager != NULL)  { delete g_MoneyManager;  g_MoneyManager = NULL; }
   if(g_TradeManager != NULL)  { delete g_TradeManager;  g_TradeManager = NULL; }
   
   Comment("");
   Print("SuperScalper EA deinitialized. Reason: ", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                              |
//+------------------------------------------------------------------+
void OnTick()
{
   //--- Check if trading is allowed
   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED) || !MQLInfoInteger(MQL_TRADE_ALLOWED))
      return;
   
   //--- Reset daily counters on new day
   CheckNewDay();
   
   //--- Check daily limits
   if(g_dailyLimitHit || g_dailyTargetHit)
   {
      ManageExistingTrades();
      UpdateDashboard();
      return;
   }
   
   //--- Manage existing trades (trailing, BE, partial close)
   ManageExistingTrades();
   
   //--- Check for new bar (if required)
   if(InpTradeOnNewBar && !IsNewBar())
   {
      UpdateDashboard();
      return;
   }
   
   //--- Session filter
   if(InpUseSessionFilter && !IsWithinSession())
   {
      UpdateDashboard();
      return;
   }
   
   //--- Spread filter
   if(!g_TradeManager.IsSpreadOK())
   {
      UpdateDashboard();
      return;
   }
   
   //--- Check max open trades
   if(g_TradeManager.CountOpenTrades() >= InpMaxOpenTrades)
   {
      UpdateDashboard();
      return;
   }
   
   //--- Get signal
   int signalScore = 0;
   int signalDirection = g_SignalEngine.GetSignal(signalScore);
   
   //--- Check minimum score
   if(MathAbs(signalScore) < InpMinSignalScore)
   {
      UpdateDashboard();
      return;
   }
   
   //--- Calculate lot size
   double atrValue = g_SignalEngine.GetATR();
   double slPoints = (InpSL_Points > 0) ? InpSL_Points : (atrValue / _Point * InpATR_SL_Multi);
   double lotSize = g_MoneyManager.CalculateLotSize(slPoints);
   
   if(lotSize <= 0)
   {
      UpdateDashboard();
      return;
   }
   
   //--- Check daily loss limit
   if(!g_MoneyManager.CheckDailyLoss(g_startBalance))
   {
      g_dailyLimitHit = true;
      Print("Daily loss limit reached. No more trades today.");
      UpdateDashboard();
      return;
   }
   
   //--- Check daily profit target
   if(InpDailyProfitTarget > 0 && g_MoneyManager.CheckDailyTarget(g_startBalance))
   {
      g_dailyTargetHit = true;
      Print("Daily profit target reached! No more trades today.");
      UpdateDashboard();
      return;
   }
   
   //--- Execute trade
   if(signalDirection > 0)
   {
      double sl = 0, tp = 0;
      g_TradeManager.CalculateSLTP(ORDER_TYPE_BUY, atrValue, sl, tp);
      
      if(g_TradeManager.OpenBuy(lotSize, sl, tp))
      {
         g_totalTrades++;
         Print(StringFormat("BUY opened | Score: %d | Lot: %.2f | SL: %.5f | TP: %.5f",
               signalScore, lotSize, sl, tp));
      }
   }
   else if(signalDirection < 0)
   {
      double sl = 0, tp = 0;
      g_TradeManager.CalculateSLTP(ORDER_TYPE_SELL, atrValue, sl, tp);
      
      if(g_TradeManager.OpenSell(lotSize, sl, tp))
      {
         g_totalTrades++;
         Print(StringFormat("SELL opened | Score: %d | Lot: %.2f | SL: %.5f | TP: %.5f",
               signalScore, lotSize, sl, tp));
      }
   }
   
   UpdateDashboard();
}

//+------------------------------------------------------------------+
//| Trade event handler                                               |
//+------------------------------------------------------------------+
void OnTrade()
{
   //--- Update daily P/L when trades close
   g_dailyPL = AccountInfoDouble(ACCOUNT_BALANCE) - g_startBalance;
}

//+------------------------------------------------------------------+
//| Check for new bar                                                 |
//+------------------------------------------------------------------+
bool IsNewBar()
{
   datetime currentBarTime = iTime(_Symbol, InpTimeframe, 0);
   if(currentBarTime == 0) return false;
   
   if(g_lastBarTime != currentBarTime)
   {
      g_lastBarTime = currentBarTime;
      return true;
   }
   return false;
}

//+------------------------------------------------------------------+
//| Check if within trading session                                   |
//+------------------------------------------------------------------+
bool IsWithinSession()
{
   MqlDateTime dt;
   TimeCurrent(dt);
   
   int hour = dt.hour;
   
   if(InpSessionStartHour < InpSessionEndHour)
   {
      return (hour >= InpSessionStartHour && hour < InpSessionEndHour);
   }
   else // Overnight session
   {
      return (hour >= InpSessionStartHour || hour < InpSessionEndHour);
   }
}

//+------------------------------------------------------------------+
//| Check for new day and reset counters                              |
//+------------------------------------------------------------------+
void CheckNewDay()
{
   static int lastDay = -1;
   MqlDateTime dt;
   TimeCurrent(dt);
   
   if(lastDay != dt.day)
   {
      lastDay = dt.day;
      g_startBalance = AccountInfoDouble(ACCOUNT_BALANCE);
      g_dailyPL = 0;
      g_dailyLimitHit = false;
      g_dailyTargetHit = false;
      g_totalTrades = 0;
      Print("New trading day started. Balance: ", g_startBalance);
   }
}

//+------------------------------------------------------------------+
//| Manage existing trades                                            |
//+------------------------------------------------------------------+
void ManageExistingTrades()
{
   g_TradeManager.ManageTrailingStop();
   g_TradeManager.ManageBreakEven();
   g_TradeManager.ManagePartialClose();
}

//+------------------------------------------------------------------+
//| Update chart dashboard                                            |
//+------------------------------------------------------------------+
void UpdateDashboard()
{
   int openTrades = g_TradeManager.CountOpenTrades();
   double currentSpread = SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   double balance = AccountInfoDouble(ACCOUNT_BALANCE);
   g_dailyPL = balance - g_startBalance;
   double dailyPLPercent = (g_startBalance > 0) ? (g_dailyPL / g_startBalance * 100.0) : 0;
   
   int signalScore = 0;
   int signalDir = g_SignalEngine.GetSignal(signalScore);
   string signalText = (signalDir > 0) ? "BUY" : (signalDir < 0) ? "SELL" : "NONE";
   
   string statusText = "";
   if(g_dailyLimitHit) statusText = " [DAILY LOSS LIMIT]";
   else if(g_dailyTargetHit) statusText = " [TARGET REACHED]";
   else if(!IsWithinSession() && InpUseSessionFilter) statusText = " [OUT OF SESSION]";
   
   string dashboard = StringFormat(
      "╔══════════════════════════════════╗\n"
      "║     SUPER SCALPER v1.0          ║\n"
      "╠══════════════════════════════════╣\n"
      "║ Balance:  $%.2f               \n"
      "║ Equity:   $%.2f               \n"
      "║ Daily P/L: %.2f%% ($%.2f)     \n"
      "╠══════════════════════════════════╣\n"
      "║ Signal: %s (Score: %d)         \n"
      "║ Spread: %.1f pts               \n"
      "║ Open:   %d / %d               \n"
      "║ Trades: %d today              \n"
      "║ Status: %s                    \n"
      "╚══════════════════════════════════╝",
      balance, equity,
      dailyPLPercent, g_dailyPL,
      signalText, signalScore,
      currentSpread,
      openTrades, InpMaxOpenTrades,
      g_totalTrades,
      statusText
   );
   
   Comment(dashboard);
}
//+------------------------------------------------------------------+
