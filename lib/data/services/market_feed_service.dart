import 'dart:async';
import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/utils/money_utils.dart';
import '../../models/enums.dart';
import '../../models/quote.dart';
import '../../models/stock.dart';
import '../../models/tick.dart';

/// Single source of truth for real-time simulated market prices.
///
/// Design highlights:
/// - Maintains one independent [Rx<Quote>] per symbol so ticks only notify
///   widgets bound to that specific symbol (zero full-list rebuilds).
/// - Uses a single 16ms frame-coalescing scheduler timer so even at 10
///   ticks/sec/stock (100 ticks/sec), UI updates are batched to <= 1 frame
///   emission per symbol while [ltpOf] always returns the synchronous latest
///   [Decimal] price.
/// - Random-walk moves (0.01%–0.15%) use exact [Decimal] math rounded to ₹0.05
///   ticks, with mild mean reversion and strict > 0 clamping.
class MarketFeedService extends GetxService with WidgetsBindingObserver {
  MarketFeedService({
    Random? random,
    bool observeAppLifecycle = true,
    bool autoStart = true,
    int initialTickRate = AppConstants.defaultTickRatePerSecond,
  })  : _random = random ?? Random(),
        _observeAppLifecycle = observeAppLifecycle,
        _autoStart = autoStart {
    tickRatePerSecond.value = initialTickRate.clamp(
      AppConstants.minTickRate,
      AppConstants.maxTickRate,
    );
    _initializeQuotes();
  }

  final Random _random;
  final bool _observeAppLifecycle;
  final bool _autoStart;

  final Map<String, Rx<Quote>> _quotes = <String, Rx<Quote>>{};
  final Map<String, Decimal> _latestLtp = <String, Decimal>{};
  final Map<String, Decimal> _previousClose = <String, Decimal>{};
  final Map<String, int> _sequences = <String, int>{};
  final Map<String, int> _nextDueMs = <String, int>{};

  final StreamController<Tick> _tickController =
      StreamController<Tick>.broadcast();

  final Rx<FeedStatus> status = FeedStatus.paused.obs;
  final RxInt tickRatePerSecond = AppConstants.defaultTickRatePerSecond.obs;
  final RxInt ticksPerSecondObserved = 0.obs;

  Timer? _schedulerTimer;
  bool _isDisposed = false;
  bool _lifecycleAttached = false;
  int _virtualClockMs = 0;
  int _lastStatsClockMs = 0;
  int _ticksSinceLastStats = 0;

  Stream<Tick> get tickStream => _tickController.stream;

  bool get isRunning => status.value == FeedStatus.running;

  void _initializeQuotes() {
    for (final Stock stock in StockCatalog.stocks) {
      final initial = Quote.initial(stock);
      _quotes[stock.symbol] = initial.obs;
      _latestLtp[stock.symbol] = stock.basePrice;
      _previousClose[stock.symbol] = stock.basePrice;
      _sequences[stock.symbol] = 0;
      _nextDueMs[stock.symbol] = _randomInitialDelayMs();
    }
  }

  @override
  void onInit() {
    super.onInit();
    if (_observeAppLifecycle) {
      try {
        WidgetsBinding.instance.addObserver(this);
        _lifecycleAttached = true;
      } catch (_) {
        // Safe no-op in pure Dart unit test environments without WidgetsBinding.
      }
    }
    if (_autoStart) {
      start();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isDisposed) return;
    switch (state) {
      case AppLifecycleState.resumed:
        resume();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        pause();
    }
  }

  /// Returns the dedicated reactive [Rx<Quote>] for [symbol].
  /// Throws [ArgumentError] only if [symbol] is not in [StockCatalog].
  Rx<Quote> quoteOf(String symbol) {
    final rx = _quotes[symbol];
    if (rx == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return rx;
  }

  /// Synchronous latest Last Traded Price for authoritative order execution.
  Decimal ltpOf(String symbol) {
    final ltp = _latestLtp[symbol];
    if (ltp == null) {
      throw ArgumentError.value(symbol, 'symbol', 'Unknown stock symbol');
    }
    return ltp;
  }

  /// Starts or resumes emitting market ticks.
  void start() {
    if (_isDisposed || _schedulerTimer != null) return;
    status.value = FeedStatus.running;
    _rescheduleAll(fromCurrentClock: true);
    _schedulerTimer = Timer.periodic(
      AppConstants.frameCoalesceInterval,
      (_) => _onSchedulerFrame(),
    );
  }

  void pause() {
    if (_isDisposed) return;
    _schedulerTimer?.cancel();
    _schedulerTimer = null;
    status.value = FeedStatus.paused;
    ticksPerSecondObserved.value = 0;
    _ticksSinceLastStats = 0;
  }

  void resume() {
    if (_isDisposed) return;
    if (_schedulerTimer == null) {
      if (_autoStart) {
      start();
    }
    }
  }

  /// Updates the per-stock tick rate live without restarting the service.
  void setTickRate(int ticksPerSec) {
    final clamped = ticksPerSec.clamp(
      AppConstants.minTickRate,
      AppConstants.maxTickRate,
    );
    if (tickRatePerSecond.value == clamped) return;
    tickRatePerSecond.value = clamped;
    _rescheduleAll(fromCurrentClock: true);
  }

  void _rescheduleAll({required bool fromCurrentClock}) {
    final base = fromCurrentClock ? _virtualClockMs : 0;
    final intervalMs = _baseIntervalMs();
    for (final symbol in StockCatalog.symbols) {
      // Stagger initial offsets across symbols so ticks don't fire in lockstep.
      final stagger = intervalMs > 1 ? _random.nextInt(intervalMs) : 0;
      _nextDueMs[symbol] = base + stagger;
    }
  }

  int _baseIntervalMs() {
    final rate = tickRatePerSecond.value;
    return (1000 / rate).round().clamp(16, 1000);
  }

  int _randomInitialDelayMs() {
    final interval = _baseIntervalMs();
    return interval > 1 ? _random.nextInt(interval) : 0;
  }

  int _nextIntervalWithJitterMs() {
    final base = _baseIntervalMs();
    // ±25% jitter keeps per-symbol cadence independent.
    final jitterSpan = max(1, (base * 0.25).round());
    final offset = _random.nextInt(jitterSpan * 2 + 1) - jitterSpan;
    return max(16, base + offset);
  }

  void _onSchedulerFrame() {
    if (_isDisposed || status.value != FeedStatus.running) return;

    final stepMs = AppConstants.frameCoalesceInterval.inMilliseconds;
    _virtualClockMs += stepMs;
    final now = DateTime.now();

    for (final stock in StockCatalog.stocks) {
      final symbol = stock.symbol;
      var dueMs = _nextDueMs[symbol] ?? _virtualClockMs;
      if (dueMs > _virtualClockMs) continue;

      // Coalesce up to 3 overdue ticks in a single frame, emitting once to UI.
      Quote? latestQuote;
      Tick? latestTick;
      var catchUpCount = 0;

      while (dueMs <= _virtualClockMs && catchUpCount < 3) {
        catchUpCount++;
        dueMs += _nextIntervalWithJitterMs();

        final prevLtp = _latestLtp[symbol]!;
        final nextLtp = _computeNextPrice(
          current: prevLtp,
          anchor: _previousClose[symbol]!,
        );
        final seq = (_sequences[symbol] ?? 0) + 1;
        _sequences[symbol] = seq;
        _latestLtp[symbol] = nextLtp;
        _ticksSinceLastStats++;

        final PriceDirection direction;
        if (nextLtp > prevLtp) {
          direction = PriceDirection.up;
        } else if (nextLtp < prevLtp) {
          direction = PriceDirection.down;
        } else {
          direction = PriceDirection.none;
        }

        final prevClose = _previousClose[symbol]!;
        final change = nextLtp - prevClose;
        final changePct = MoneyUtils.calculatePercentChange(
          change: change,
          previousClose: prevClose,
        );

        latestQuote = Quote(
          symbol: symbol,
          ltp: nextLtp,
          previousClose: prevClose,
          change: change,
          changePercent: changePct,
          lastDirection: direction,
          sequence: seq,
          updatedAt: now,
        );
        latestTick = Tick(
          symbol: symbol,
          price: nextLtp,
          previousPrice: prevLtp,
          direction: direction,
          sequence: seq,
          timestamp: now,
        );
      }

      if (dueMs <= _virtualClockMs) {
        dueMs = _virtualClockMs + _nextIntervalWithJitterMs();
      }
      _nextDueMs[symbol] = dueMs;

      if (latestQuote != null) {
        _quotes[symbol]!.value = latestQuote;
      }
      if (latestTick != null && !_tickController.isClosed) {
        _tickController.add(latestTick);
      }
    }

    if (_virtualClockMs - _lastStatsClockMs >= 1000) {
      ticksPerSecondObserved.value = _ticksSinceLastStats;
      _ticksSinceLastStats = 0;
      _lastStatsClockMs = _virtualClockMs;
    }
  }

  /// Random walk ±0.01%–0.15% with mild mean reversion and ₹0.05 tick rounding.
  Decimal _computeNextPrice({
    required Decimal current,
    required Decimal anchor,
  }) {
    // Deviation ratio in integer basis points to avoid double conversion.
    // Mild mean reversion: 50% baseline, nudged up to ±12% toward anchor.
    var upProbability = 0.50;
    if (current > anchor) {
      final overRatio = MoneyUtils.divideToScale(
        current - anchor,
        anchor,
        scale: 4,
      );
      if (overRatio > Decimal.parse('0.01')) {
        upProbability = 0.40;
      } else {
        upProbability = 0.46;
      }
    } else if (current < anchor) {
      final underRatio = MoneyUtils.divideToScale(
        anchor - current,
        anchor,
        scale: 4,
      );
      if (underRatio > Decimal.parse('0.01')) {
        upProbability = 0.60;
      } else {
        upProbability = 0.54;
      }
    }

    final isUp = _random.nextDouble() < upProbability;
    // 1 to 15 basis points => 0.01% to 0.15%
    final bps = 1 + _random.nextInt(15);
    final pctFactor = Decimal.fromInt(bps) * Decimal.parse('0.0001');
    final rawMove = current * pctFactor;
    final candidate = isUp ? (current + rawMove) : (current - rawMove);

    var rounded = MoneyUtils.roundToTick(
      candidate,
      tickSize: AppConstants.tickSize,
    );

    // Ensure non-zero movement on meaningful moves unless clamped at min price.
    if (rounded == current && bps >= 3) {
      final nudged =
          isUp ? (current + AppConstants.tickSize) : (current - AppConstants.tickSize);
      rounded = MoneyUtils.roundToTick(
        nudged,
        tickSize: AppConstants.tickSize,
      );
    }

    if (rounded < AppConstants.minStockPrice) {
      return AppConstants.minStockPrice;
    }
    return rounded;
  }

  /// Cleanly stops timers and streams (also invoked by [onClose]).
  void disposeFeed() {
    if (_isDisposed) return;
    _isDisposed = true;
    _schedulerTimer?.cancel();
    _schedulerTimer = null;
    status.value = FeedStatus.paused;
    if (_lifecycleAttached) {
      try {
        WidgetsBinding.instance.removeObserver(this);
      } catch (_) {}
      _lifecycleAttached = false;
    }
    if (!_tickController.isClosed) {
      _tickController.close();
    }
  }

  @override
  void onClose() {
    disposeFeed();
    super.onClose();
  }
}
