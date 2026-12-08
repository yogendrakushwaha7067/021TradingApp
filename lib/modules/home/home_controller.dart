import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app.dart';
import '../../app/routes/app_routes.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../data/services/market_feed_service.dart';

class HomeController extends GetxController {
  HomeController({
    WalletRepository? walletRepo,
    MarketFeedService? feed,
  })  : _walletRepo = walletRepo ?? Get.find<WalletRepository>(),
        _feed = feed ?? Get.find<MarketFeedService>();

  final WalletRepository _walletRepo;
  final MarketFeedService _feed;

  final RxInt currentTab = 0.obs;
  final RxBool showPerformanceOverlay = false.obs;
  final RxBool isDarkMode = true.obs;

  WalletRepository get walletRepo => _walletRepo;
  MarketFeedService get feed => _feed;

  void setTab(int index) {
    if (index >= 0 && index <= 3) {
      currentTab.value = index;
    }
  }

  void togglePerformanceOverlay(bool enabled) {
    showPerformanceOverlay.value = enabled;
    TradingApp.performanceOverlayNotifier.value = enabled;
  }

  void toggleDarkMode(bool dark) {
    isDarkMode.value = dark;
    final mode = dark ? ThemeMode.dark : ThemeMode.light;
    TradingApp.themeModeNotifier.value = mode;
    Get.changeThemeMode(mode);
  }

  void openNewOrderTicket() {
    Get.toNamed(AppRoutes.orderTicket);
  }
}
