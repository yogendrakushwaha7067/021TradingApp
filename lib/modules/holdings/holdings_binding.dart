import 'package:get/get.dart';

import 'holdings_controller.dart';

class HoldingsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<HoldingsController>(() => HoldingsController());
  }
}
