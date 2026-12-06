//+------------------------------------------------------------------+
//|                  GOLD HUNTER AI                                  |
//|                  Exness MT5 Scalping EA                          |
//+------------------------------------------------------------------+
#property copyright "Gold Hunter AI"
#property version   "1.00"
#property strict

#include <Trade/Trade.mqh>

CTrade trade;

// Trading settings
input double LotSize = 0.01;
input int StopLossPoints = 300;
input int TakeProfitPoints = 450;
input int FastEMA = 9;
input int SlowEMA = 21;
input int RSIPeriod = 14;
input double DailyLossLimit = 3.0;
input int MaxSpreadPoints = 50;

// Indicator handles
int fastHandle;
int slowHandle;
int rsiHandle;

// Daily protection
double startingBalance;
int currentDay;

datetime lastBar = 0;

//+------------------------------------------------------------------+
int OnInit()
{
   trade.SetExpertMagicNumber(20261207);

   fastHandle = iMA(_Symbol, PERIOD_M1, FastEMA, 0,
                    MODE_EMA, PRICE_CLOSE);

   slowHandle = iMA(_Symbol, PERIOD_M1, SlowEMA, 0,
                    MODE_EMA, PRICE_CLOSE);

   rsiHandle = iRSI(_Symbol, PERIOD_M1, RSIPeriod,
                    PRICE_CLOSE);

   if(fastHandle == INVALID_HANDLE ||
      slowHandle == INVALID_HANDLE ||
      rsiHandle == INVALID_HANDLE)
      return INIT_FAILED;

   startingBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   currentDay = -1;

   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   IndicatorRelease(fastHandle);
   IndicatorRelease(slowHandle);
   IndicatorRelease(rsiHandle);
}

//+------------------------------------------------------------------+
void OnTick()
{
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);

   if(currentDay != dt.day_of_year)
   {
      currentDay = dt.day_of_year;
      startingBalance = AccountInfoDouble(ACCOUNT_BALANCE);
   }

   double equity = AccountInfoDouble(ACCOUNT_EQUITY);

   if(equity <= startingBalance - DailyLossLimit)
      return;

   if(PositionSelect(_Symbol))
      return;

   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);

   double point = SymbolInfoDouble(_Symbol, SYMBOL_POINT);

   if(point <= 0) return;

   double spread = (ask - bid) / point;

   if(spread > MaxSpreadPoints)
      return;

   datetime barTime = iTime(_Symbol, PERIOD_M1, 0);

   if(barTime == lastBar)
      return;

   lastBar = barTime;

   double fast[3], slow[3], rsi[3];

   ArraySetAsSeries(fast, true);
   ArraySetAsSeries(slow, true);
   ArraySetAsSeries(rsi, true);

   if(CopyBuffer(fastHandle, 0, 0, 3, fast) < 3) return;
   if(CopyBuffer(slowHandle, 0, 0, 3, slow) < 3) return;
   if(CopyBuffer(rsiHandle, 0, 0, 3, rsi) < 3) return;

   // BUY signal
   if(fast[1] > slow[1] &&
      fast[2] <= slow[2] &&
      rsi[1] > 50 && rsi[1] < 70)
   {
      double sl = NormalizeDouble(
         ask - StopLossPoints * point, _Digits);

      double tp = NormalizeDouble(
         ask + TakeProfitPoints * point, _Digits);

      trade.Buy(LotSize, _Symbol, 0, sl, tp,
                "Gold Hunter BUY");
   }

   // SELL signal
   if(fast[1] < slow[1] &&
      fast[2] >= slow[2] &&
      rsi[1] < 50 && rsi[1] > 30)
   {
      double sl = NormalizeDouble(
         bid + StopLossPoints * point, _Digits);

      double tp = NormalizeDouble(
         bid - TakeProfitPoints * point, _Digits);

      trade.Sell(LotSize, _Symbol, 0, sl, tp,
                 "Gold Hunter SELL");
   }
}
//+------------------------------------------------------------------+
