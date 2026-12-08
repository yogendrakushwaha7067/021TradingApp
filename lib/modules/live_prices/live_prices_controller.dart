import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/stock_catalog.dart';
import '../../data/services/market_feed_service.dart';
import '../../models/stock.dart';

class LivePricesController extends GetxController {
  LivePricesController({MarketFeedService? feedService})
      : _feed = feedService ?? Get.find<MarketFeedService>();

  final MarketFeedService _feed;

  List<Stock> get stocks => StockCatalog.stocks;

  MarketFeedService get feed => _feed;

  void openOrderTicket(String symbol) {
    Get.toNamed(
      AppRoutes.orderTicket,
      arguments: {'symbol': symbol},
    );
  }
}
