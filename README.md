# PulseTrade — Simulated Real-Time Trading App (Flutter + GetX + Decimal)

A dense-data, real-time simulated Indian equities trading application built on Flutter stable with **GetX**, **get_storage**, **Decimal/Rational** exact arithmetic, and **Material 3**.

---

## Screenshots

| Watchlist | Live Prices | Order Ticket | Holdings & Orders |
| --- | --- | --- | --- |
| _[Add Watchlist screenshot]_ | _[Add Live Prices screenshot]_ | _[Add Order Ticket screenshot]_ | _[Add Holdings screenshot]_ |

---

## Features Checklist

- **Mock Market Feed (`MarketFeedService`)**
  - Single source of truth registered permanently at startup (`GetxService`).
  - Independent `Rx<Quote>` per symbol (10 NSE stocks: `RELIANCE`, `TCS`, `INFY`, `HDFCBANK`, `ICICIBANK`, `SBIN`, `ITC`, `LT`, `BHARTIARTL`, `AXISBANK`).
  - Exact `Decimal` random-walk ticks (`±0.01%–0.15%`) with mild mean reversion, `₹0.05` tick rounding, and strict `> 0` clamping.
  - Configurable live tick rate (`1`, `2`, `5`, `10` ticks/sec/stock) with per-symbol jitter and `16ms` frame coalescing.
  - `WidgetsBindingObserver` pauses feed in background and resumes cleanly on foreground without stale prices.
- **Watchlist**
  - Multiple watchlists: create, rename, delete (with confirmation), duplicate/length/empty inline validation.
  - Seeded default `Watchlist 1` on first launch; handles zero-watchlist and empty-watchlist states gracefully.
  - Multi-select stock picker marking already-added stocks as disabled/added.
  - Drag-to-reorder (`ReorderableListView.builder` + `ValueKey`) and swipe/tap to remove with `UNDO` snackbar.
  - Full persistence via `get_storage` across restarts; defensive loading ignores unknown symbols and corrupted JSON.
- **Live Prices**
  - All 10 stocks with isolated `FlashPrice` (400ms green/red flash animation) and `PriceCell` widgets.
  - Live tick-rate & throughput banner (`ticks/s/stock` and observed total `ticks/s`) + AppBar quick control.
  - Tap any row to launch the Buy/Sell ticket pre-filled for that stock.
- **Buy/Sell Ticket & Orders**
  - Side toggle (`BUY` / `SELL`), integer-only quantity input, stock selector dropdown, live LTP flash, and live projected order value.
  - Inline validation (empty, zero, negative, fractional, max `1,000,000`, insufficient balance evaluated live as LTP moves, oversell / not held).
  - Double-submit guard (`isSubmitting`), synchronous submit-time LTP execution (`feed.ltpOf(symbol)`), and atomic transactional commit with rollback on failure.
  - Order Confirmation summary (`Done` / `View Holdings`) and newest-first Orders history tab.
- **Holdings**
  - Live per-row LTP, Current Value (`qty × LTP`), and P&L (`₹` & `%`).
  - Pinned aggregate summary card (`Invested`, `Current Value`, `Total P&L`) computed from the exact same per-symbol `Rx<Quote>` snapshot on the same frame as rows.
  - Sort by P&L, Current Value, or Symbol with Asc/Desc toggle and `400ms` throttled live re-sorting paused during active scroll gestures.
- **Settings & Diagnostics**
  - Tick-rate slider and presets (`1/s`, `2/s`, `5/s Stress`, `10/s Stress`), live feed Pause/Resume, Flutter Performance Overlay toggle, Dark/Light theme toggle, and confirmed Demo Data Reset (`₹10,00,000.00`).

---

## Architecture & Folder Structure

```text
lib/
  main.dart                       # App entry point & StorageService initialization
  app/
    app.dart                      # GetMaterialApp, themes, performance overlay notifier
    bindings/initial_binding.dart # Permanent services & repositories
    routes/                       # Named routes (/home, /order-ticket, /order-confirmation)
    theme/app_theme.dart          # Material 3 Light/Dark themes + TradingColors + tabular figures
  core/
    constants/                    # AppConstants, 10-stock StockCatalog
    errors/                       # Typed domain exceptions
    extensions/                   # Decimal display extensions
    utils/                        # MoneyUtils (Decimal/Rational), AppFormatters (en_IN)
  models/                         # Immutable Stock, Quote, Tick, Order, Holding, Watchlist, Wallet, enums
  data/
    services/                     # MarketFeedService, StorageService, OrderExecutionService
    repositories/                 # WalletRepository, HoldingsRepository, OrderRepository, WatchlistRepository
  modules/
    home/                         # IndexedStack 4-tab shell + AppBar + FAB
    watchlist/                    # Multi-watchlist CRUD, stock picker sheet, reorderable rows
    live_prices/                  # 10-stock market overview + feed banner
    order_ticket/                 # Buy/Sell ticket + Order Confirmation view
    holdings/                     # Pinned summary card, sort bar, live P&L rows
    orders/                       # Newest-first order history tab
    settings/                     # Tick-rate, performance overlay, theme, reset bottom sheet
  widgets/                        # FlashPrice, PriceCell, ChangeText, EmptyState
```

---

## How the Mock Market Feed Works

1. **Per-Symbol Reactive State**: `MarketFeedService` maintains a plain `Map<String, Rx<Quote>>` (NOT a single `RxMap`), so updating `RELIANCE` never notifies widgets observing `TCS`.
2. **Random Walk in Decimal**: Each tick computes a basis-point move (`0.01%–0.15%`) with mild mean reversion around the session `previousClose`, rounds to the nearest `₹0.05` tick via `MoneyUtils.roundToTick`, and clamps to `>= ₹0.05`.
3. **16ms Frame Coalescing**: A single `Timer.periodic(16ms)` scheduler steps a virtual clock, tracks per-symbol next-due timestamps with `±25%` jitter, updates synchronous `_latestLtp[symbol]` immediately (so `ltpOf(symbol)` is always exact at order submit time), and emits at most **one** `Rx<Quote>` update per symbol per frame (`~60fps`).

---

## How UI Rebuilds Are Minimized

- **Leaf-only `Obx`**: `ListView` / `ReorderableListView` builders never wrap the list in an `Obx` that reads tick data. Only `FlashPrice` and `ChangeText` / `HoldingRow`'s reactive right column subscribe to a single symbol's `Rx<Quote>`.
- **Isolated Animations**: `FlashPrice` owns its own `AnimationController` triggered via GetX `ever(quoteRx, ...)` and uses `AnimatedBuilder` + `child` so the `Text` child is not rebuilt during the 400ms color fade.
- **`RepaintBoundary` & `ValueKey`**: Every list row is wrapped in `RepaintBoundary` and keyed by `ValueKey(symbol)` (or `ValueKey('${watchlist.id}::$symbol')`) so drags, deletions, and re-sorts preserve exact widget/subscription bindings.
- **Throttled Holdings Re-sort**: `HoldingsController` marks rows dirty on ticks and re-evaluates sort order at most every `400ms`, skipping re-sorts while the user is actively scrolling and only mutating `sortedHoldings` when rank order actually changes.

---

## Money Handling & Rounding Policy

- **Zero `double` arithmetic**: All prices, quantities × price, wallet balances, average costs, and P&L use `Decimal` and `Rational` (`decimal` package).
- **Exact `en_IN` String Formatting**: `AppFormatters.formatDecimalIndian` groups digits using pure `String` formatting on `Decimal.toStringAsFixed(2)` so large values never pass through `double`.
- **Rounding Policy**:
  - **Prices**: Rounded to nearest `₹0.05` tick.
  - **Order Total**: Exact `Decimal.fromInt(qty) * executedPrice` (2 decimal places).
  - **Average Cost (`avgCost`)**: Computed with `Rational` division capped at `scale: 6` (`MoneyUtils.divideToScale`) internally to prevent cumulative rounding drift across sequential partial buys; displayed rounded to 2 decimal places (`₹`). On partial sell, `avgCost` stays unchanged.
  - **Percentages**: Rounded to 2 decimal places (`scale: 2`), guarded against division by zero.

---

## Persistence Approach

- Backed by `get_storage` wrapped in `StorageService` (with an injectable `KeyValueStore` interface for deterministic in-memory unit tests).
- All `Decimal` fields (`wallet_balance`, `avgCost`, `executedPrice`, `totalValue`) are serialized as **strings**.
- Mutations persist immediately on user/order actions (never on price ticks).
- Defensive deserialization silently skips corrupted JSON records and unknown stock symbols, falling back to safe defaults without crashing.

---

## Running & Testing

```bash
# Install dependencies & run app
flutter pub get && flutter run

# Static analysis (zero warnings)
flutter analyze

# Run unit & widget tests
flutter test
```

### Changing Tick Rate Live
Tap the **`2/s` chip** or **Settings (`tune`) icon** in the AppBar (or the **`Tick Rate`** button in the Live Prices banner) to adjust the slider (`1–10 ticks/s/stock`) or tap presets (`1/s`, `2/s`, `5/s Stress`, `10/s Stress`). Changes take effect immediately without restart and persist across launches.

---

## Testing Stress Mode (10 ticks/sec/stock = 100 ticks/sec)

1. Open **Settings & Diagnostics** from the AppBar and select **`10/s (Stress)`** — the diagnostics card confirms `Feed Running • 10 ticks/s/stock` and observed throughput near `100 ticks/sec across 10 stocks`.
2. Toggle **Flutter Performance Overlay** ON in the same sheet and scroll through **Live Prices**, **Watchlist** (with all 10 stocks added), and **Holdings** (with all 10 stocks held): UI & GPU frame bars remain green under 16ms frame budgets because of `16ms` tick coalescing, leaf-level `Obx`, `RepaintBoundary`, and `400ms` throttled sorting.
3. Automated verification in `test/market_feed_service_test.dart` runs `MarketFeedService` at `10 ticks/s/stock` under `fakeAsync` and verifies rate adherence, per-symbol Rx independence, live rate switching, pause/resume consistency, and strict `> 0` price bounds.

---

## Known Limitations & Trade-offs

- **Mock Feed & Local Persistence**: Market ticks and order fills are simulated client-side with `get_storage`; there is no order-book depth, slippage, brokerage/STT fee calculation, or server synchronization.
- **Session Reference Anchor**: `previousClose` resets to catalog base prices on app cold start rather than persisting simulated intraday closes across restarts.
- **Single-frame Coalescing**: At `10 ticks/s/stock`, `16ms` coalescing batches ticks per frame; UI displays the latest frame price cleanly while `ltpOf(symbol)` always exposes the exact latest tick synchronously at order submission.
