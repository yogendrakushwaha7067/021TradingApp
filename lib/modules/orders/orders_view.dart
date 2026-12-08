import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/theme/app_theme.dart';
import '../../core/extensions/decimal_extensions.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../widgets/empty_state.dart';
import 'orders_controller.dart';

class OrdersView extends GetView<OrdersController> {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final orders = controller.orders;
      if (orders.isEmpty) {
        return EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'No orders yet',
          message:
              'Placed BUY and SELL market orders will appear here with execution details.',
          actionLabel: 'Place Order',
          onAction: controller.openOrderTicket,
        );
      }

      return ListView.separated(
        itemCount: orders.length,
        separatorBuilder: (_, _) => const Divider(),
        itemBuilder: (context, index) {
          final order = orders[index];
          return _OrderRow(
            key: ValueKey(order.id),
            order: order,
            onTap: () => controller.openOrderTicket(order.symbol),
          );
        },
      );
    });
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({
    super.key,
    required this.order,
    required this.onTap,
  });

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tradingColors = TradingColors.of(context);
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? tradingColors.gain : tradingColors.loss;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 48,
              padding: const EdgeInsets.symmetric(vertical: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sideColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                order.side.label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: sideColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.symbol,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${AppFormatters.formatQuantity(order.quantity)} @ ${order.executedPrice.toInr()}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)
                        .merge(AppTheme.tabularNumberStyle),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  order.totalValue.toInr(),
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600)
                      .merge(AppTheme.tabularNumberStyle),
                ),
                const SizedBox(height: 2),
                Text(
                  AppFormatters.formatOrderTimestamp(order.timestamp),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
