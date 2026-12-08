import 'package:decimal/decimal.dart';

/// Application-wide constants for trading rules, market feed, and storage.
abstract final class AppConstants {
  static const String appName = 'PulseTrade';

  // Market Feed defaults & constraints
  static const int defaultTickRatePerSecond = 2;
  static const List<int> tickRatePresets = [1, 2, 5, 10];
  static const int minTickRate = 1;
  static const int maxTickRate = 10;

  /// Tick size of ₹0.05 (5 paise), matching NSE equity tick granularity.
  static final Decimal tickSize = Decimal.parse('0.05');

  /// Minimum allowed stock price so prices never reach zero or negative.
  static final Decimal minStockPrice = Decimal.parse('0.05');

  /// Coalescing window (~16ms / 60fps) for UI updates under high tick load.
  static const Duration frameCoalesceInterval = Duration(milliseconds: 16);

  /// Duration for price tick green/red flash animation.
  static const Duration flashDuration = Duration(milliseconds: 400);

  /// Throttle duration for live re-sorting in Holdings to prevent flicker.
  static const Duration holdingsSortThrottle = Duration(milliseconds: 400);

  // Trading & Wallet rules
  static final Decimal startingBalance = Decimal.parse('1000000.00');
  static const int maxOrderQuantity = 1000000;
  static const int maxWatchlistNameLength = 30;
  static const String defaultWatchlistName = 'Watchlist 1';

  // Storage keys (get_storage)
  static const String storageContainer = 'trading_app_storage';
  static const String keyWalletBalance = 'wallet_balance';
  static const String keyHoldings = 'holdings';
  static const String keyOrders = 'orders';
  static const String keyWatchlists = 'watchlists';
  static const String keyActiveWatchlistId = 'active_watchlist_id';
  static const String keyTickRate = 'tick_rate_per_second';
  static const String keySeededWatchlist = 'seeded_default_watchlist';
}
