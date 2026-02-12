//+------------------------------------------------------------------+
//|                                                MoneyManager.mqh  |
//|                                    Smart Bot MT5 - Super Scalper |
//|                              Risk & Money Management Module       |
//+------------------------------------------------------------------+
#property copyright "SuperScalper Bot"
#property version   "1.00"

//+------------------------------------------------------------------+
//| Money Manager Class                                               |
//| Handles lot sizing, risk calculation, and daily limits             |
//+------------------------------------------------------------------+
class CMoneyManager
{
private:
   double            m_riskPercent;
   double            m_fixedLot;
   double            m_maxLot;
   double            m_minLot;
   double            m_maxDailyLoss;
   double            m_dailyProfitTarget;
   
   double            NormalizeLot(double lot);
   
public:
                     CMoneyManager();
                    ~CMoneyManager();
   
   void              Init(double riskPercent, double fixedLot, 
                         double maxLot, double minLot,
                         double maxDailyLoss, double dailyProfitTarget);
   
   double            CalculateLotSize(double slPoints);
   bool              CheckDailyLoss(double startBalance);
   bool              CheckDailyTarget(double startBalance);
   double            GetRiskAmount();
};

//+------------------------------------------------------------------+
//| Constructor                                                       |
//+------------------------------------------------------------------+
CMoneyManager::CMoneyManager()
{
   m_riskPercent      = 1.0;
   m_fixedLot         = 0.0;
   m_maxLot           = 10.0;
   m_minLot           = 0.01;
   m_maxDailyLoss     = 3.0;
   m_dailyProfitTarget = 0;
}

//+------------------------------------------------------------------+
//| Destructor                                                        |
//+------------------------------------------------------------------+
CMoneyManager::~CMoneyManager()
{
}

//+------------------------------------------------------------------+
//| Initialize money manager                                          |
//+------------------------------------------------------------------+
void CMoneyManager::Init(double riskPercent, double fixedLot,
                         double maxLot, double minLot,
                         double maxDailyLoss, double dailyProfitTarget)
{
   m_riskPercent       = riskPercent;
   m_fixedLot          = fixedLot;
   m_maxLot            = maxLot;
   m_minLot            = minLot;
   m_maxDailyLoss      = maxDailyLoss;
   m_dailyProfitTarget = dailyProfitTarget;
   
   Print("Money Manager initialized: Risk=", m_riskPercent, "% MaxDailyLoss=", m_maxDailyLoss, "%");
}

//+------------------------------------------------------------------+
//| Calculate lot size based on risk percentage                       |
//+------------------------------------------------------------------+
double CMoneyManager::CalculateLotSize(double slPoints)
{
   //--- If fixed lot is set, use it
   if(m_fixedLot > 0)
      return NormalizeLot(m_fixedLot);
   
   //--- Calculate risk-based lot size
   double balance    = AccountInfoDouble(ACCOUNT_BALANCE);
   double riskAmount = balance * m_riskPercent / 100.0;
   
   if(slPoints <= 0)
   {
      Print("WARNING: SL points is zero or negative, using minimum lot");
      return NormalizeLot(m_minLot);
   }
   
   //--- Get tick value and tick size
   string symbol = _Symbol;
   double tickValue = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_VALUE);
   double tickSize  = SymbolInfoDouble(symbol, SYMBOL_TRADE_TICK_SIZE);
   double point     = SymbolInfoDouble(symbol, SYMBOL_POINT);
   
   if(tickValue <= 0 || tickSize <= 0 || point <= 0)
   {
      Print("WARNING: Invalid symbol info, using minimum lot");
      return NormalizeLot(m_minLot);
   }
   
   //--- Calculate: lot = riskAmount / (slPoints * point / tickSize * tickValue)
   double slValue = slPoints * point / tickSize * tickValue;
   
   if(slValue <= 0)
   {
      Print("WARNING: SL value calculation error, using minimum lot");
      return NormalizeLot(m_minLot);
   }
   
   double lot = riskAmount / slValue;
   
   return NormalizeLot(lot);
}

//+------------------------------------------------------------------+
//| Normalize lot size to broker requirements                         |
//+------------------------------------------------------------------+
double CMoneyManager::NormalizeLot(double lot)
{
   string symbol = _Symbol;
   
   double lotMin  = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MIN);
   double lotMax  = SymbolInfoDouble(symbol, SYMBOL_VOLUME_MAX);
   double lotStep = SymbolInfoDouble(symbol, SYMBOL_VOLUME_STEP);
   
   //--- Apply our limits
   if(lotMin < m_minLot) lotMin = m_minLot;
   if(lotMax > m_maxLot) lotMax = m_maxLot;
   
   //--- Clamp
   if(lot < lotMin) lot = lotMin;
   if(lot > lotMax) lot = lotMax;
   
   //--- Round to lot step
   if(lotStep > 0)
      lot = MathFloor(lot / lotStep) * lotStep;
   
   //--- Final normalization
   lot = NormalizeDouble(lot, 2);
   
   return lot;
}

//+------------------------------------------------------------------+
//| Check if daily loss limit has been reached                        |
//| Returns: true = OK to trade, false = limit reached                |
//+------------------------------------------------------------------+
bool CMoneyManager::CheckDailyLoss(double startBalance)
{
   if(m_maxDailyLoss <= 0) return true;
   
   double currentBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   double currentEquity  = AccountInfoDouble(ACCOUNT_EQUITY);
   
   //--- Use the lower of balance and equity for safety
   double currentValue = MathMin(currentBalance, currentEquity);
   double loss = startBalance - currentValue;
   double lossPercent = (startBalance > 0) ? (loss / startBalance * 100.0) : 0;
   
   if(lossPercent >= m_maxDailyLoss)
   {
      Print(StringFormat("Daily loss limit reached: %.2f%% (limit: %.2f%%)", 
            lossPercent, m_maxDailyLoss));
      return false;
   }
   
   return true;
}

//+------------------------------------------------------------------+
//| Check if daily profit target has been reached                     |
//| Returns: true = target reached, false = not yet                   |
//+------------------------------------------------------------------+
bool CMoneyManager::CheckDailyTarget(double startBalance)
{
   if(m_dailyProfitTarget <= 0) return false;
   
   double currentBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   double profit = currentBalance - startBalance;
   double profitPercent = (startBalance > 0) ? (profit / startBalance * 100.0) : 0;
   
   if(profitPercent >= m_dailyProfitTarget)
   {
      Print(StringFormat("Daily profit target reached: %.2f%% (target: %.2f%%)",
            profitPercent, m_dailyProfitTarget));
      return true;
   }
   
   return false;
}

//+------------------------------------------------------------------+
//| Get current risk amount in account currency                       |
//+------------------------------------------------------------------+
double CMoneyManager::GetRiskAmount()
{
   return AccountInfoDouble(ACCOUNT_BALANCE) * m_riskPercent / 100.0;
}
//+------------------------------------------------------------------+
