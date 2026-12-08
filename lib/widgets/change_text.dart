import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';
import '../core/extensions/decimal_extensions.dart';

/// Displays signed price/P&L change and percentage with tabular alignment.
class ChangeText extends StatelessWidget {
  const ChangeText({
    super.key,
    required this.change,
    required this.changePercent,
    this.showCurrencySymbol = false,
    this.style,
  });

  final Decimal change;
  final Decimal changePercent;
  final bool showCurrencySymbol;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colors = TradingColors.of(context);
    final Color color;
    if (change > Decimal.zero) {
      color = colors.gain;
    } else if (change < Decimal.zero) {
      color = colors.loss;
    } else {
      color = Theme.of(context).colorScheme.onSurfaceVariant;
    }

    final changeStr = showCurrencySymbol
        ? change.toInr(showPlusSign: true)
        : change.toSignedChange();
    final pctStr = changePercent.toPercentString();

    final effectiveStyle = (style ??
            Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ) ??
            const TextStyle(fontSize: 12))
        .copyWith(color: color)
        .merge(AppTheme.tabularNumberStyle);

    return Text(
      '$changeStr ($pctStr)',
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: effectiveStyle,
    );
  }
}
