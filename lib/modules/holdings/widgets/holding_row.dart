import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/extensions/decimal_extensions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/money_utils.dart';
import '../../../data/services/market_feed_service.dart';
import '../../../models/holding.dart';
import '../../../widgets/change_text.dart';
import '../../../widgets/flash_price.dart';

/// Isolated holding row listening only to its own symbol's [Rx<Quote>].
class HoldingRow extends StatelessWidget {
  const HoldingRow({
    super.key,
    required this.holding,
    required this.onTap,
  });

  final Holding holding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final feed = Get.find<MarketFeedService>();
    final quoteRx = feed.quoteOf(holding.symbol);
    final invested = holding.investedValue;

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          holding.symbol,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${AppFormatters.formatQuantity(holding.quantity)} qty',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              )
                              .merge(AppTheme.tabularNumberStyle),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Avg ${holding.avgCost.toInr()}',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant)
                          .merge(AppTheme.tabularNumberStyle),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          'LTP ',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        FlashPrice(
                          symbol: holding.symbol,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Obx(() {
                final ltp = quoteRx.value.ltp;
                final currentValue = ltp * Decimal.fromInt(holding.quantity);
                final pnl = MoneyUtils.calculatePnl(
                  qty: holding.quantity,
                  avgCost: holding.avgCost,
                  ltp: ltp,
                );
                final pnlPct = MoneyUtils.calculatePnlPercent(
                  pnl: pnl,
                  invested: invested,
                );

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ChangeText(
                      change: pnl,
                      changePercent: pnlPct,
                      showCurrencySymbol: true,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Cur ${currentValue.toInr()}',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(fontWeight: FontWeight.w500)
                          .merge(AppTheme.tabularNumberStyle),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Inv ${invested.toInr()}',
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant)
                          .merge(AppTheme.tabularNumberStyle),
                    ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
