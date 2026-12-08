import 'package:get/get.dart';

import '../../modules/home/home_binding.dart';
import '../../modules/home/home_view.dart';
import '../../modules/order_ticket/order_confirmation_view.dart';
import '../../modules/order_ticket/order_ticket_binding.dart';
import '../../modules/order_ticket/order_ticket_view.dart';
import 'app_routes.dart';

abstract final class AppPages {
  static final List<GetPage<dynamic>> pages = [
    GetPage(
      name: AppRoutes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: AppRoutes.orderTicket,
      page: () => const OrderTicketView(),
      binding: OrderTicketBinding(),
    ),
    GetPage(
      name: AppRoutes.orderConfirmation,
      page: () => const OrderConfirmationView(),
    ),
  ];
}
