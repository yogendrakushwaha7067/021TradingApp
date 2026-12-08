import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../models/enums.dart';
import 'live_prices_controller.dart';
import 'widgets/live_price_row.dart';

class LivePricesView extends GetView<LivePricesController> {
  const LivePricesView({super.key, this.onOpenSettings});

  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stocks = controller.stocks;

    return Column(
      children: [
        _FeedStatusBanner(
          controller: controller,
          onOpenSettings: onOpenSettings,
        ),
        const Divider(),
        Expanded(
          child: ListView.separated(
            itemCount: stocks.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final stock = stocks[index];
              return LivePriceRow(
                key: ValueKey(stock.symbol),
                stock: stock,
                onTap: () => controller.openOrderTicket(stock.symbol),
              );
            },
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          color: theme.colorScheme.surfaceContainerLow,
          child: Text(
            'Tap any stock to place a simulated MARKET order',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

class _FeedStatusBanner extends StatelessWidget {
  const _FeedStatusBanner({
    required this.controller,
    required this.onOpenSettings,
  });

  final LivePricesController controller;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: theme.colorScheme.surfaceContainerLow,
      child: Row(
        children: [
          Obx(() {
            final isRunning =
                controller.feed.status.value == FeedStatus.running;
            final rate = controller.feed.tickRatePerSecond.value;
            final observed = controller.feed.ticksPerSecondObserved.value;
            return Expanded(
              child: Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 9,
                    color: isRunning ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isRunning
                          ? 'LIVE FEED • $rate ticks/s/stock ($observed ticks/s total)'
                          : 'FEED PAUSED',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          if (onOpenSettings != null)
            TextButton.icon(
              onPressed: onOpenSettings,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              ),
              icon: const Icon(Icons.speed, size: 16),
              label: const Text('Tick Rate'),
            ),
        ],
      ),
    );
  }
}
