import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../data/repositories/order_repository.dart';
import '../../models/order.dart';

class OrdersController extends GetxController {
  OrdersController({OrderRepository? orderRepo})
      : _orderRepo = orderRepo ?? Get.find<OrderRepository>();

  final OrderRepository _orderRepo;

  RxList<Order> get orders => _orderRepo.orders;

  void openOrderTicket([String? symbol]) {
    Get.toNamed(
      AppRoutes.orderTicket,
      arguments: symbol != null ? {'symbol': symbol} : null,
    );
  }
}
