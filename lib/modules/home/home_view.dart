import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../core/extensions/decimal_extensions.dart';
import '../holdings/holdings_view.dart';
import '../live_prices/live_prices_view.dart';
import '../orders/orders_view.dart';
import '../settings/settings_sheet.dart';
import '../watchlist/watchlist_view.dart';
import 'home_controller.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  static const List<String> _tabTitles = [
    'Watchlist',
    'Live Prices',
    'Holdings',
    'Orders',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Obx(() {
          final idx = controller.currentTab.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_tabTitles[idx]),
              Text(
                'Cash: ${controller.walletRepo.balance.value.toInr()}',
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)
                    .merge(AppTheme.tabularNumberStyle),
              ),
            ],
          );
        }),
        actions: [
          Obx(() {
            final rate = controller.feed.tickRatePerSecond.value;
            return ActionChip(
              avatar: const Icon(Icons.speed, size: 15),
              label: Text(
                '$rate/s',
                style: AppTheme.tabularNumberStyle,
              ),
              visualDensity: VisualDensity.compact,
              onPressed: () => SettingsSheet.show(context),
            );
          }),
          IconButton(
            tooltip: 'Settings & Diagnostics',
            icon: const Icon(Icons.tune),
            onPressed: () => SettingsSheet.show(context),
          ),
        ],
      ),
      body: Obx(() {
        return IndexedStack(
          index: controller.currentTab.value,
          children: [
            const WatchlistView(),
            LivePricesView(
              onOpenSettings: () => SettingsSheet.show(context),
            ),
            const HoldingsView(),
            const OrdersView(),
          ],
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: controller.openNewOrderTicket,
        icon: const Icon(Icons.swap_vert),
        label: const Text('Trade'),
      ),
      bottomNavigationBar: Obx(() {
        return NavigationBar(
          selectedIndex: controller.currentTab.value,
          onDestinationSelected: controller.setTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.bookmark_border),
              selectedIcon: Icon(Icons.bookmark),
              label: 'Watchlist',
            ),
            NavigationDestination(
              icon: Icon(Icons.show_chart),
              selectedIcon: Icon(Icons.ssid_chart),
              label: 'Live Prices',
            ),
            NavigationDestination(
              icon: Icon(Icons.pie_chart_outline),
              selectedIcon: Icon(Icons.pie_chart),
              label: 'Holdings',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Orders',
            ),
          ],
        );
      }),
    );
  }
}
