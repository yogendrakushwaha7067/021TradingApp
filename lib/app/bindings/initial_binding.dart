import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/holdings_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../data/repositories/watchlist_repository.dart';
import '../../data/services/market_feed_service.dart';
import '../../data/services/order_execution_service.dart';
import '../../data/services/storage_service.dart';

/// Registers permanent app-wide services and repositories at startup.
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    final storage = Get.find<StorageService>();
    final savedRate = storage.readRaw(AppConstants.keyTickRate);
    final initialRate = savedRate is num
        ? savedRate.toInt()
        : AppConstants.defaultTickRatePerSecond;

    Get.put<MarketFeedService>(
      MarketFeedService(initialTickRate: initialRate),
      permanent: true,
    );
    Get.put<WalletRepository>(WalletRepository(), permanent: true);
    Get.put<HoldingsRepository>(HoldingsRepository(), permanent: true);
    Get.put<OrderRepository>(OrderRepository(), permanent: true);
    Get.put<WatchlistRepository>(WatchlistRepository(), permanent: true);
    Get.put<OrderExecutionService>(OrderExecutionService(), permanent: true);
  }
}
