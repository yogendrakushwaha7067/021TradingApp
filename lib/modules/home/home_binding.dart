import 'package:get/get.dart';

import '../holdings/holdings_binding.dart';
import '../holdings/holdings_controller.dart';
import '../live_prices/live_prices_binding.dart';
import '../orders/orders_binding.dart';
import '../watchlist/watchlist_binding.dart';
import 'home_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    final home = Get.put<HomeController>(HomeController());
    WatchlistBinding().dependencies();
    LivePricesBinding().dependencies();
    HoldingsBinding().dependencies();
    OrdersBinding().dependencies();

    Get.find<HoldingsController>().attachExploreCallback(() => home.setTab(1));
  }
}
