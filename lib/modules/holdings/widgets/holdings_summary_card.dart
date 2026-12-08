import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/decimal_extensions.dart';
import '../../../widgets/change_text.dart';
import '../holdings_controller.dart';

/// Pinned portfolio summary card recomputing exact totals from per-symbol Rx.
class HoldingsSummaryCard extends StatelessWidget {
  const HoldingsSummaryCard({
    super.key,
    required this.controller,
  });

  final HoldingsController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Obx(() {
            final holdings = controller.holdingsRepo.holdings;
            // Read each held symbol's Rx<Quote> so summary updates in sync
            // on the exact same tick frame as individual rows.
            final agg = HoldingsController.computeAggregate(
              holdings: holdings,
              ltpLookup: (symbol) => controller.feed.quoteOf(symbol).value.ltp,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _MetricColumn(
                        label: 'Invested',
                        value: agg.totalInvested.toInr(),
                        theme: theme,
                      ),
                    ),
                    Expanded(
                      child: _MetricColumn(
                        label: 'Current Value',
                        value: agg.currentValue.toInr(),
                        alignEnd: true,
                        theme: theme,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total P&L',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    ChangeText(
                      change: agg.totalPnl,
                      changePercent: agg.totalPnlPercent,
                      showCurrencySymbol: true,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.label,
    required this.value,
    required this.theme,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final ThemeData theme;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700)
              .merge(AppTheme.tabularNumberStyle),
        ),
      ],
    );
  }
}
