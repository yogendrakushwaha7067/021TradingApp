import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../app/theme/app_theme.dart';
import '../../core/extensions/decimal_extensions.dart';
import '../../core/utils/formatters.dart';
import '../../data/services/order_execution_service.dart';
import '../../models/enums.dart';
import '../home/home_controller.dart';

class OrderConfirmationView extends StatelessWidget {
  const OrderConfirmationView({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments;
    if (args is! OrderExecutionResult) {
      return Scaffold(
        appBar: AppBar(title: const Text('Order Confirmation')),
        body: Center(
          child: FilledButton(
            onPressed: () => Get.back(),
            child: const Text('Done'),
          ),
        ),
      );
    }

    final order = args.order;
    final newBalance = args.newBalance;
    final theme = Theme.of(context);
    final tradingColors = TradingColors.of(context);
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? tradingColors.gain : tradingColors.loss;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Executed'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      CircleAvatar(
                        radius: 34,
                        backgroundColor: sideColor.withValues(alpha: 0.15),
                        child: Icon(
                          Icons.check_circle,
                          size: 40,
                          color: sideColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${order.side.label} ${order.symbol}',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Chip(
                        label: Text(
                          order.status.label,
                          style: TextStyle(
                            color: sideColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        backgroundColor: sideColor.withValues(alpha: 0.12),
                        side: BorderSide.none,
                      ),
                      const SizedBox(height: 20),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _DetailRow(
                                label: 'Quantity',
                                value:
                                    '${AppFormatters.formatQuantity(order.quantity)} shares',
                              ),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Executed Price',
                                value: order.executedPrice.toInr(),
                              ),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Order Value',
                                value: order.totalValue.toInr(),
                                emphasize: true,
                              ),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'New Wallet Balance',
                                value: newBalance.toInr(),
                              ),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Order ID',
                                value: order.id,
                              ),
                              const Divider(height: 20),
                              _DetailRow(
                                label: 'Timestamp',
                                value: AppFormatters.formatOrderTimestamp(
                                  order.timestamp,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Get.until(
                          (route) =>
                              route.settings.name == AppRoutes.home ||
                              route.isFirst,
                        );
                      },
                      child: const Text('Done'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        if (Get.isRegistered<HomeController>()) {
                          Get.find<HomeController>().setTab(2);
                        }
                        Get.until(
                          (route) =>
                              route.settings.name == AppRoutes.home ||
                              route.isFirst,
                        );
                      },
                      child: const Text('View Holdings'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: (emphasize
                    ? theme.textTheme.titleMedium
                    : theme.textTheme.bodyMedium)
                ?.copyWith(fontWeight: FontWeight.w600)
                .merge(AppTheme.tabularNumberStyle),
          ),
        ),
      ],
    );
  }
}
