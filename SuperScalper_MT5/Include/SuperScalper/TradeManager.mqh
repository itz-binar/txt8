//+------------------------------------------------------------------+
//|                                                TradeManager.mqh  |
//|                                    Smart Bot MT5 - Super Scalper |
//|                    Trade Execution, Trailing, BE & Partial Close  |
//+------------------------------------------------------------------+
#property copyright "SuperScalper Bot"
#property version   "1.00"

#include <Trade/Trade.mqh>
#include <Trade/PositionInfo.mqh>

//+------------------------------------------------------------------+
//| Trade Manager Class                                               |
//| Handles order execution, trailing stops, break-even, partial close|
//+------------------------------------------------------------------+
class CTradeManager
{
private:
   CTrade            m_trade;
   CPositionInfo     m_position;
   
   //--- Settings
   int               m_magicNumber;
   string            m_comment;
   int               m_maxSpread;
   
   //--- SL/TP
   int               m_slPoints;
   int               m_tpPoints;
   double            m_atrSLMulti;
   double            m_atrTPMulti;
   double            m_riskReward;
   
   //--- Trailing
   bool              m_useTrailing;
   int               m_trailStart;
   int               m_trailStep;
   
   //--- Break-Even
   bool              m_useBreakEven;
   int               m_beStart;
   int               m_beOffset;
   
   //--- Partial Close
   bool              m_usePartialClose;
   double            m_partialPercent;
   int               m_partialStart;
   
   //--- Max trades
   int               m_maxOpenTrades;
   
   //--- Track partial close status per ticket
   ulong             m_partialClosedTickets[];
   bool              IsPartialClosed(ulong ticket);
   void              AddPartialClosed(ulong ticket);
   
public:
                     CTradeManager();
                    ~CTradeManager();
   
   void              Init(int magicNumber, string comment, int maxSpread,
                         int slPoints, int tpPoints,
                         double atrSLMulti, double atrTPMulti, double riskReward,
                         bool useTrailing, int trailStart, int trailStep,
                         bool useBreakEven, int beStart, int beOffset,
                         bool usePartialClose, double partialPercent, int partialStart,
                         int maxOpenTrades);
   
   //--- Trade execution
   bool              OpenBuy(double lot, double sl, double tp);
   bool              OpenSell(double lot, double sl, double tp);
   void              CalculateSLTP(ENUM_ORDER_TYPE type, double atrValue, double &sl, double &tp);
   
   //--- Trade management
   void              ManageTrailingStop();
   void              ManageBreakEven();
   void              ManagePartialClose();
   
   //--- Utilities
   bool              IsSpreadOK();
   int               CountOpenTrades();
};

//+------------------------------------------------------------------+
//| Constructor                                                       |
//+------------------------------------------------------------------+
CTradeManager::CTradeManager()
{
   m_magicNumber    = 0;
   m_maxSpread      = 20;
   m_slPoints       = 0;
   m_tpPoints       = 0;
   m_atrSLMulti     = 1.5;
   m_atrTPMulti     = 2.0;
   m_riskReward     = 1.5;
   m_useTrailing    = true;
   m_trailStart     = 15;
   m_trailStep      = 5;
   m_useBreakEven   = true;
   m_beStart        = 10;
   m_beOffset       = 2;
   m_usePartialClose = true;
   m_partialPercent = 50.0;
   m_partialStart   = 20;
   m_maxOpenTrades  = 3;
}

//+------------------------------------------------------------------+
//| Destructor                                                        |
//+------------------------------------------------------------------+
CTradeManager::~CTradeManager()
{
}

//+------------------------------------------------------------------+
//| Initialize trade manager                                          |
//+------------------------------------------------------------------+
void CTradeManager::Init(int magicNumber, string comment, int maxSpread,
                         int slPoints, int tpPoints,
                         double atrSLMulti, double atrTPMulti, double riskReward,
                         bool useTrailing, int trailStart, int trailStep,
                         bool useBreakEven, int beStart, int beOffset,
                         bool usePartialClose, double partialPercent, int partialStart,
                         int maxOpenTrades)
{
   m_magicNumber     = magicNumber;
   m_comment         = comment;
   m_maxSpread       = maxSpread;
   m_slPoints        = slPoints;
   m_tpPoints        = tpPoints;
   m_atrSLMulti      = atrSLMulti;
   m_atrTPMulti      = atrTPMulti;
   m_riskReward      = riskReward;
   m_useTrailing     = useTrailing;
   m_trailStart      = trailStart;
   m_trailStep       = trailStep;
   m_useBreakEven    = useBreakEven;
   m_beStart         = beStart;
   m_beOffset        = beOffset;
   m_usePartialClose = usePartialClose;
   m_partialPercent  = partialPercent;
   m_partialStart    = partialStart;
   m_maxOpenTrades   = maxOpenTrades;
   
   //--- Configure trade object
   m_trade.SetExpertMagicNumber(m_magicNumber);
   m_trade.SetDeviationInPoints(10);
   m_trade.SetTypeFilling(ORDER_FILLING_FOK);
   m_trade.SetAsyncMode(false);
   
   Print("Trade Manager initialized: Magic=", m_magicNumber, " MaxSpread=", m_maxSpread);
}

//+------------------------------------------------------------------+
//| Calculate SL and TP prices                                        |
//+------------------------------------------------------------------+
void CTradeManager::CalculateSLTP(ENUM_ORDER_TYPE type, double atrValue, double &sl, double &tp)
{
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   
   double slDistance = 0;
   double tpDistance = 0;
   
   //--- Calculate SL distance
   if(m_slPoints > 0)
      slDistance = m_slPoints * point;
   else if(atrValue > 0)
      slDistance = atrValue * m_atrSLMulti;
   else
      slDistance = 100 * point; // Fallback: 100 points
   
   //--- Calculate TP distance
   if(m_tpPoints > 0)
      tpDistance = m_tpPoints * point;
   else if(atrValue > 0)
      tpDistance = atrValue * m_atrTPMulti;
   else
      tpDistance = 150 * point; // Fallback: 150 points
   
   //--- Ensure minimum risk:reward ratio
   if(m_riskReward > 0 && slDistance > 0)
   {
      double minTP = slDistance * m_riskReward;
      if(tpDistance < minTP)
         tpDistance = minTP;
   }
   
   //--- Calculate actual prices
   if(type == ORDER_TYPE_BUY)
   {
      sl = NormalizeDouble(ask - slDistance, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS));
      tp = NormalizeDouble(ask + tpDistance, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS));
   }
   else // SELL
   {
      sl = NormalizeDouble(bid + slDistance, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS));
      tp = NormalizeDouble(bid - tpDistance, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS));
   }
   
   //--- Validate against minimum stop level
   int stopLevel = (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   double minDistance = stopLevel * point;
   
   if(type == ORDER_TYPE_BUY)
   {
      if(ask - sl < minDistance) sl = NormalizeDouble(ask - minDistance, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS));
      if(tp - ask < minDistance) tp = NormalizeDouble(ask + minDistance, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS));
   }
   else
   {
      if(sl - bid < minDistance) sl = NormalizeDouble(bid + minDistance, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS));
      if(bid - tp < minDistance) tp = NormalizeDouble(bid - minDistance, (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS));
   }
}

//+------------------------------------------------------------------+
//| Open a BUY trade                                                  |
//+------------------------------------------------------------------+
bool CTradeManager::OpenBuy(double lot, double sl, double tp)
{
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   
   if(!m_trade.Buy(lot, _Symbol, ask, sl, tp, m_comment))
   {
      Print("ERROR: Buy failed. Code: ", m_trade.ResultRetcode(), 
            " Desc: ", m_trade.ResultRetcodeDescription());
      return false;
   }
   
   Print(StringFormat("BUY executed: Lot=%.2f Price=%.5f SL=%.5f TP=%.5f", 
         lot, ask, sl, tp));
   return true;
}

//+------------------------------------------------------------------+
//| Open a SELL trade                                                 |
//+------------------------------------------------------------------+
bool CTradeManager::OpenSell(double lot, double sl, double tp)
{
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   
   if(!m_trade.Sell(lot, _Symbol, bid, sl, tp, m_comment))
   {
      Print("ERROR: Sell failed. Code: ", m_trade.ResultRetcode(),
            " Desc: ", m_trade.ResultRetcodeDescription());
      return false;
   }
   
   Print(StringFormat("SELL executed: Lot=%.2f Price=%.5f SL=%.5f TP=%.5f",
         lot, bid, sl, tp));
   return true;
}

//+------------------------------------------------------------------+
//| Manage trailing stop for all open positions                       |
//+------------------------------------------------------------------+
void CTradeManager::ManageTrailingStop()
{
   if(!m_useTrailing) return;
   
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   int digits   = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(!m_position.SelectByIndex(i)) continue;
      if(m_position.Magic() != m_magicNumber) continue;
      if(m_position.Symbol() != _Symbol) continue;
      
      double openPrice = m_position.PriceOpen();
      double currentSL = m_position.StopLoss();
      double currentTP = m_position.TakeProfit();
      
      if(m_position.PositionType() == POSITION_TYPE_BUY)
      {
         double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
         double profitPoints = (bid - openPrice) / point;
         
         if(profitPoints >= m_trailStart)
         {
            double newSL = NormalizeDouble(bid - m_trailStep * point, digits);
            
            if(newSL > currentSL || currentSL == 0)
            {
               if(!m_trade.PositionModify(m_position.Ticket(), newSL, currentTP))
               {
                  Print("WARNING: Failed to modify trailing SL for ticket ", m_position.Ticket());
               }
            }
         }
      }
      else if(m_position.PositionType() == POSITION_TYPE_SELL)
      {
         double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
         double profitPoints = (openPrice - ask) / point;
         
         if(profitPoints >= m_trailStart)
         {
            double newSL = NormalizeDouble(ask + m_trailStep * point, digits);
            
            if(newSL < currentSL || currentSL == 0)
            {
               if(!m_trade.PositionModify(m_position.Ticket(), newSL, currentTP))
               {
                  Print("WARNING: Failed to modify trailing SL for ticket ", m_position.Ticket());
               }
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Manage break-even for all open positions                          |
//+------------------------------------------------------------------+
void CTradeManager::ManageBreakEven()
{
   if(!m_useBreakEven) return;
   
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   int digits   = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(!m_position.SelectByIndex(i)) continue;
      if(m_position.Magic() != m_magicNumber) continue;
      if(m_position.Symbol() != _Symbol) continue;
      
      double openPrice = m_position.PriceOpen();
      double currentSL = m_position.StopLoss();
      double currentTP = m_position.TakeProfit();
      
      if(m_position.PositionType() == POSITION_TYPE_BUY)
      {
         double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
         double profitPoints = (bid - openPrice) / point;
         
         // Only move to BE if SL is still below open price
         if(profitPoints >= m_beStart && (currentSL < openPrice || currentSL == 0))
         {
            double newSL = NormalizeDouble(openPrice + m_beOffset * point, digits);
            
            if(!m_trade.PositionModify(m_position.Ticket(), newSL, currentTP))
            {
               Print("WARNING: Failed to set break-even for ticket ", m_position.Ticket());
            }
            else
            {
               Print("Break-even set for BUY ticket ", m_position.Ticket());
            }
         }
      }
      else if(m_position.PositionType() == POSITION_TYPE_SELL)
      {
         double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
         double profitPoints = (openPrice - ask) / point;
         
         // Only move to BE if SL is still above open price
         if(profitPoints >= m_beStart && (currentSL > openPrice || currentSL == 0))
         {
            double newSL = NormalizeDouble(openPrice - m_beOffset * point, digits);
            
            if(!m_trade.PositionModify(m_position.Ticket(), newSL, currentTP))
            {
               Print("WARNING: Failed to set break-even for ticket ", m_position.Ticket());
            }
            else
            {
               Print("Break-even set for SELL ticket ", m_position.Ticket());
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Manage partial close for all open positions                       |
//+------------------------------------------------------------------+
void CTradeManager::ManagePartialClose()
{
   if(!m_usePartialClose) return;
   
   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(!m_position.SelectByIndex(i)) continue;
      if(m_position.Magic() != m_magicNumber) continue;
      if(m_position.Symbol() != _Symbol) continue;
      
      ulong ticket = m_position.Ticket();
      
      //--- Skip if already partially closed
      if(IsPartialClosed(ticket)) continue;
      
      double openPrice = m_position.PriceOpen();
      double volume    = m_position.Volume();
      
      //--- Calculate partial close volume
      double closeVolume = NormalizeDouble(volume * m_partialPercent / 100.0, 2);
      double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
      double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
      
      if(closeVolume < minLot) continue;
      closeVolume = MathFloor(closeVolume / lotStep) * lotStep;
      
      //--- Check remaining volume would be valid
      double remainingVolume = volume - closeVolume;
      if(remainingVolume < minLot)
      {
         closeVolume = volume - minLot;
         if(closeVolume < minLot) continue;
         closeVolume = MathFloor(closeVolume / lotStep) * lotStep;
      }
      
      if(m_position.PositionType() == POSITION_TYPE_BUY)
      {
         double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
         double profitPoints = (bid - openPrice) / point;
         
         if(profitPoints >= m_partialStart)
         {
            if(m_trade.PositionClosePartial(ticket, closeVolume))
            {
               AddPartialClosed(ticket);
               Print(StringFormat("Partial close BUY: Ticket=%d Closed=%.2f Remaining=%.2f",
                     ticket, closeVolume, remainingVolume));
            }
         }
      }
      else if(m_position.PositionType() == POSITION_TYPE_SELL)
      {
         double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
         double profitPoints = (openPrice - ask) / point;
         
         if(profitPoints >= m_partialStart)
         {
            if(m_trade.PositionClosePartial(ticket, closeVolume))
            {
               AddPartialClosed(ticket);
               Print(StringFormat("Partial close SELL: Ticket=%d Closed=%.2f Remaining=%.2f",
                     ticket, closeVolume, remainingVolume));
            }
         }
      }
   }
}

//+------------------------------------------------------------------+
//| Check if spread is within acceptable range                        |
//+------------------------------------------------------------------+
bool CTradeManager::IsSpreadOK()
{
   int currentSpread = (int)SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   return (currentSpread <= m_maxSpread);
}

//+------------------------------------------------------------------+
//| Count open trades for this EA                                     |
//+------------------------------------------------------------------+
int CTradeManager::CountOpenTrades()
{
   int count = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(!m_position.SelectByIndex(i)) continue;
      if(m_position.Magic() == m_magicNumber && m_position.Symbol() == _Symbol)
         count++;
   }
   return count;
}

//+------------------------------------------------------------------+
//| Check if a ticket has been partially closed                       |
//+------------------------------------------------------------------+
bool CTradeManager::IsPartialClosed(ulong ticket)
{
   int size = ArraySize(m_partialClosedTickets);
   for(int i = 0; i < size; i++)
   {
      if(m_partialClosedTickets[i] == ticket)
         return true;
   }
   return false;
}

//+------------------------------------------------------------------+
//| Add ticket to partial closed list                                 |
//+------------------------------------------------------------------+
void CTradeManager::AddPartialClosed(ulong ticket)
{
   int size = ArraySize(m_partialClosedTickets);
   ArrayResize(m_partialClosedTickets, size + 1);
   m_partialClosedTickets[size] = ticket;
   
   //--- Clean up old tickets (keep last 100)
   if(ArraySize(m_partialClosedTickets) > 100)
   {
      int removeCount = ArraySize(m_partialClosedTickets) - 50;
      for(int i = 0; i < 50; i++)
         m_partialClosedTickets[i] = m_partialClosedTickets[i + removeCount];
      ArrayResize(m_partialClosedTickets, 50);
   }
}
//+------------------------------------------------------------------+
