import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../core/extensions/decimal_extensions.dart';
import '../../data/repositories/holdings_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../data/repositories/watchlist_repository.dart';
import '../../data/services/market_feed_service.dart';
import '../../data/services/storage_service.dart';
import '../../models/enums.dart';
import '../home/home_controller.dart';

/// Debug & trading settings bottom sheet: tick rate, feed status, overlay, reset.
class SettingsSheet extends StatelessWidget {
  const SettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const SettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final feed = Get.find<MarketFeedService>();
    final wallet = Get.find<WalletRepository>();
    final home = Get.find<HomeController>();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Settings & Feed Diagnostics',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 10),
          Obx(() {
            final isRunning = feed.status.value == FeedStatus.running;
            final rate = feed.tickRatePerSecond.value;
            final observed = feed.ticksPerSecondObserved.value;

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 10,
                          color: isRunning ? Colors.green : Colors.orange,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isRunning
                                ? 'Feed Running • $rate ticks/s/stock'
                                : 'Feed Paused',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        OutlinedButton(
                          onPressed: isRunning ? feed.pause : feed.resume,
                          child: Text(isRunning ? 'Pause' : 'Resume'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Observed throughput: $observed ticks/sec across 10 stocks',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Slider(
                      value: rate.toDouble(),
                      min: AppConstants.minTickRate.toDouble(),
                      max: AppConstants.maxTickRate.toDouble(),
                      divisions:
                          AppConstants.maxTickRate - AppConstants.minTickRate,
                      label: '$rate/s',
                      onChanged: (val) => _updateTickRate(feed, val.round()),
                    ),
                    Wrap(
                      spacing: 8,
                      children: AppConstants.tickRatePresets.map((preset) {
                        final isStress = preset >= 5;
                        return ChoiceChip(
                          label: Text(
                            isStress ? '$preset/s (Stress)' : '$preset/s',
                          ),
                          selected: rate == preset,
                          visualDensity: VisualDensity.compact,
                          onSelected: (_) => _updateTickRate(feed, preset),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                Obx(() {
                  return SwitchListTile(
                    title: const Text('Flutter Performance Overlay'),
                    subtitle: const Text('Show GPU/UI frame raster graphs'),
                    value: home.showPerformanceOverlay.value,
                    onChanged: home.togglePerformanceOverlay,
                  );
                }),
                const Divider(),
                Obx(() {
                  return SwitchListTile(
                    title: const Text('Dark Theme'),
                    subtitle: const Text('Switch between Dark and Light UI'),
                    value: home.isDarkMode.value,
                    onChanged: home.toggleDarkMode,
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              title: const Text('Reset Demo Data'),
              subtitle: Obx(
                () => Text(
                  'Balance: ${wallet.balance.value.toInr()} • Resets wallet to ₹10,00,000, clears holdings & orders',
                ),
              ),
              trailing: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                ),
                onPressed: () => _confirmReset(context),
                child: const Text('Reset'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _updateTickRate(MarketFeedService feed, int rate) {
    feed.setTickRate(rate);
    Get.find<StorageService>().writeRaw(AppConstants.keyTickRate, rate);
  }

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Reset All Trading Data?'),
          content: const Text(
            'This restores wallet balance to ₹10,00,000.00, clears all holdings and order history, and restores Watchlist 1.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await Get.find<WalletRepository>().reset();
      await Get.find<HoldingsRepository>().reset();
      await Get.find<OrderRepository>().reset();
      await Get.find<WatchlistRepository>().reset();
      _updateTickRate(
        Get.find<MarketFeedService>(),
        AppConstants.defaultTickRatePerSecond,
      );
      if (context.mounted) {
        Navigator.of(context).pop();
      }
      Get.snackbar(
        'Data Reset',
        'Wallet, holdings, orders, and watchlists restored to defaults.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(12),
      );
    } catch (_) {
      Get.snackbar(
        'Reset Failed',
        'Could not reset stored data.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(12),
      );
    }
  }
}
