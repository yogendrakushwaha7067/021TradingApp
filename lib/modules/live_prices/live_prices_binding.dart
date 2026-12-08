import 'package:get/get.dart';

import 'live_prices_controller.dart';

class LivePricesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<LivePricesController>(() => LivePricesController());
  }
}
