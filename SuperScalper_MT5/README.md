# 🚀 SuperScalper MT5 — Smart Scalping Bot

A professional-grade MetaTrader 5 Expert Advisor designed for **super scalping** with multi-indicator signal confirmation, advanced risk management, and intelligent trade management.

---

## 📋 Features

### Signal Engine (7 Indicators Combined)
| # | Indicator | Signal Type |
|---|-----------|-------------|
| 1 | **EMA Crossover** (Fast/Slow) | Trend direction & momentum |
| 2 | **EMA Trend Filter** (50 EMA) | Trend confirmation |
| 3 | **RSI** (7-period) | Overbought/Oversold bounce |
| 4 | **Bollinger Bands** | Band bounce & squeeze |
| 5 | **Stochastic** (%K/%D cross) | Momentum reversal |
| 6 | **MACD** (histogram) | Momentum confirmation |
| 7 | **Price Action** | Engulfing, Pin Bar, Strong candles |

Trades are only opened when **multiple signals agree** (configurable minimum score 1–5).

### Risk Management
- **Percentage-based lot sizing** — risk a fixed % of balance per trade
- **Fixed lot option** — override with a specific lot size
- **Max daily loss limit** — stops trading when daily loss % is reached
- **Daily profit target** — locks in profits when target is hit
- **Max open trades** — prevents over-exposure
- **Spread filter** — avoids trading during high-spread conditions

### Trade Management
- **ATR-based dynamic SL/TP** — adapts to market volatility
- **Fixed SL/TP option** — use specific point values
- **Trailing Stop** — locks in profits as price moves favorably
- **Break-Even** — moves SL to entry + offset when in profit
- **Partial Close** — takes partial profits at configurable level
- **Session Filter** — trades only during specified hours

---

## 📁 File Structure

```
SuperScalper_MT5/
├── Experts/
│   └── SuperScalper.mq5          ← Main EA file
├── Include/
│   └── SuperScalper/
│       ├── SignalEngine.mqh      ← Multi-indicator signal logic
│       ├── MoneyManager.mqh      ← Risk & lot calculation
│       └── TradeManager.mqh      ← Order execution & management
├── Presets/
│   ├── SuperScalper_Conservative.set  ← Low-risk preset
│   └── SuperScalper_Aggressive.set    ← High-frequency preset
└── README.md                     ← This file
```

---

## 🔧 Installation

### Step 1: Copy Files
1. Open MetaTrader 5
2. Go to **File → Open Data Folder**
3. Copy files to the correct locations:
   - `Experts/SuperScalper.mq5` → `MQL5/Experts/`
   - `Include/SuperScalper/` folder → `MQL5/Include/SuperScalper/`
   - `Presets/*.set` → `MQL5/Presets/`

### Step 2: Compile
1. Open **MetaEditor** (F4 in MT5)
2. Open `Experts/SuperScalper.mq5`
3. Press **Compile** (F7)
4. Ensure no errors in the output

### Step 3: Attach to Chart
1. In MT5, open a chart (recommended: **EURUSD M1** or **GBPUSD M1**)
2. Drag `SuperScalper` from the Navigator → Expert Advisors
3. Enable **Allow Algo Trading** in the EA settings
4. Configure parameters or load a preset

---

## ⚙️ Parameters Guide

### General Settings
| Parameter | Default | Description |
|-----------|---------|-------------|
| Magic Number | 202602 | Unique ID for this EA's trades |
| Trade Comment | SuperScalp | Comment attached to trades |
| Max Spread | 20 | Maximum allowed spread (points) |
| Trade Only on New Bar | true | Prevents multiple signals per candle |

### Session Filter
| Parameter | Default | Description |
|-----------|---------|-------------|
| Use Session Filter | true | Enable/disable time filter |
| Session Start Hour | 2 | Start trading (server time) |
| Session End Hour | 21 | Stop trading (server time) |

### Signal Settings
| Parameter | Default | Description |
|-----------|---------|-------------|
| Timeframe | M1 | Scalping timeframe |
| Fast EMA | 8 | Fast moving average period |
| Slow EMA | 21 | Slow moving average period |
| Trend EMA | 50 | Trend filter EMA period |
| RSI Period | 7 | RSI calculation period |
| RSI OB/OS | 75/25 | Overbought/Oversold levels |
| BB Period | 20 | Bollinger Bands period |
| BB Deviation | 2.0 | Bollinger Bands std deviation |
| ATR Period | 14 | ATR for volatility measurement |
| Min Signal Score | 3 | Minimum indicators agreeing (1-5) |

### Risk Management
| Parameter | Default | Description |
|-----------|---------|-------------|
| Risk Per Trade | 1.0% | Percentage of balance risked |
| Fixed Lot | 0.0 | Fixed lot size (0 = use risk%) |
| Max Lot | 10.0 | Maximum allowed lot size |
| Max Open Trades | 3 | Maximum simultaneous positions |
| Max Daily Loss | 3.0% | Stop trading at this daily loss |
| Daily Profit Target | 2.0% | Stop trading at this daily profit |

### SL/TP Settings
| Parameter | Default | Description |
|-----------|---------|-------------|
| Fixed SL | 0 | Fixed SL in points (0 = ATR-based) |
| Fixed TP | 0 | Fixed TP in points (0 = ATR-based) |
| ATR SL Multiplier | 1.5 | SL = ATR × this value |
| ATR TP Multiplier | 2.0 | TP = ATR × this value |
| Min Risk:Reward | 1.5 | Minimum R:R ratio enforced |

### Trailing Stop & Break-Even
| Parameter | Default | Description |
|-----------|---------|-------------|
| Use Trailing | true | Enable trailing stop |
| Trail Start | 15 pts | Start trailing at this profit |
| Trail Step | 5 pts | Trail distance behind price |
| Use Break-Even | true | Enable break-even |
| BE Start | 10 pts | Move to BE at this profit |
| BE Offset | 2 pts | Points above entry for BE |

### Partial Close
| Parameter | Default | Description |
|-----------|---------|-------------|
| Use Partial Close | true | Enable partial profit taking |
| Partial % | 50% | Percentage of position to close |
| Partial Start | 20 pts | Close partial at this profit |

---

## 📊 Recommended Settings by Pair

### EURUSD (M1)
- Fast EMA: 8, Slow EMA: 21, Trend EMA: 50
- RSI: 7 (OB: 75, OS: 25)
- Min Signal Score: 3
- ATR SL Multi: 1.5, ATR TP Multi: 2.0
- Max Spread: 15

### GBPUSD (M1)
- Fast EMA: 8, Slow EMA: 21, Trend EMA: 50
- RSI: 7 (OB: 70, OS: 30)
- Min Signal Score: 3
- ATR SL Multi: 1.8, ATR TP Multi: 2.5
- Max Spread: 20

### USDJPY (M1)
- Fast EMA: 5, Slow EMA: 13, Trend EMA: 34
- RSI: 5 (OB: 75, OS: 25)
- Min Signal Score: 3
- ATR SL Multi: 1.5, ATR TP Multi: 2.0
- Max Spread: 15

### XAUUSD / Gold (M1)
- Fast EMA: 8, Slow EMA: 21, Trend EMA: 50
- RSI: 7 (OB: 70, OS: 30)
- Min Signal Score: 4
- ATR SL Multi: 2.0, ATR TP Multi: 3.0
- Max Spread: 30

---

## 🎯 Strategy Logic

### Entry Conditions (BUY example)
1. ✅ Fast EMA crosses above Slow EMA (or is clearly above)
2. ✅ Price is above Trend EMA (bullish trend)
3. ✅ RSI bouncing from oversold or trending up in neutral zone
4. ✅ Price bouncing from lower Bollinger Band
5. ✅ Stochastic %K crossing above %D in oversold zone
6. ✅ MACD histogram increasing (momentum building)
7. ✅ Bullish candlestick pattern (engulfing, hammer, strong candle)

**Trade opens when ≥ MinSignalScore indicators agree.**

### Exit Conditions
- **Stop Loss** hit (ATR-based or fixed)
- **Take Profit** hit (ATR-based or fixed)
- **Trailing Stop** triggered
- **Partial close** at intermediate profit level

### Risk Flow
```
New Tick
  → Check daily limits (loss/profit)
  → Check session hours
  → Check spread
  → Check max open trades
  → Generate signal (score 0-7)
  → If score ≥ minimum → Calculate lot → Open trade
  → Manage existing: Trail → Break-Even → Partial Close
```

---

## ⚠️ Important Notes

1. **Always backtest first** — Use the MT5 Strategy Tester before live trading
2. **Start on demo** — Run on a demo account for at least 2-4 weeks
3. **Low spread broker** — Scalping requires tight spreads (ECN/Raw recommended)
4. **VPS recommended** — For consistent execution, use a VPS near your broker
5. **M1 timeframe** — This EA is optimized for 1-minute scalping
6. **Avoid news** — Major news events cause spread spikes and slippage
7. **Monitor daily** — Check the EA's performance and adjust if needed

---

## 🔄 Optimization Tips

1. Use MT5 Strategy Tester with **"Every tick based on real ticks"** mode
2. Optimize `InpMinSignalScore` first (try 2, 3, 4)
3. Then optimize EMA periods together
4. Then optimize ATR multipliers for SL/TP
5. Finally fine-tune trailing and break-even settings
6. Always use **out-of-sample testing** (optimize on 70% data, test on 30%)

---

## 📜 License

This EA is provided as-is for educational and personal trading purposes. Trading forex involves significant risk. Past performance does not guarantee future results. Use at your own risk.
