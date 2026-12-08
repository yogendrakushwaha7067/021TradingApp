import 'package:get/get.dart';

import 'order_ticket_controller.dart';

class OrderTicketBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<OrderTicketController>(() => OrderTicketController());
  }
}
