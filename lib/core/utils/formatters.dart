import 'package:decimal/decimal.dart';
import 'package:intl/intl.dart';

/// Indian numbering and currency formatters backed by exact Decimal strings.
///
/// Never converts [Decimal] values to `double` during formatting so arbitrarily
/// large or exact values cannot lose precision.
abstract final class AppFormatters {
  static final NumberFormat _intIndianFormat = NumberFormat('#,##,##0', 'en_IN');
  static final DateFormat _orderTimestampFormat =
      DateFormat('dd MMM yyyy, HH:mm:ss');
  static final DateFormat _shortTimeFormat = DateFormat('HH:mm:ss');

  /// Formats an integer quantity with Indian grouping (e.g. 1,00,000).
  static String formatQuantity(int quantity) {
    return _intIndianFormat.format(quantity);
  }

  /// Formats a [Decimal] using Indian grouping (e.g. `10,00,000.00`).
  static String formatDecimalIndian(Decimal value, {int decimals = 2}) {
    final rounded = value.round(scale: decimals);
    final isNegative = rounded < Decimal.zero;
    final absVal = isNegative ? -rounded : rounded;
    final fixed = absVal.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final fracPart = parts.length > 1 ? '.${parts[1]}' : '';
    final groupedInt = _groupIndianDigits(intPart);
    return '${isNegative ? '-' : ''}$groupedInt$fracPart';
  }

  /// Formats a [Decimal] as INR currency (e.g. `₹10,00,000.00`).
  static String formatInr(Decimal value, {bool showPlusSign = false}) {
    final rounded = value.round(scale: 2);
    if (rounded < Decimal.zero) {
      return '-₹${formatDecimalIndian(-rounded)}';
    }
    final prefix = showPlusSign && rounded > Decimal.zero ? '+₹' : '₹';
    return '$prefix${formatDecimalIndian(rounded)}';
  }

  /// Formats a signed price change without currency symbol (e.g. `+12.50` / `-4.20`).
  static String formatSignedChange(Decimal value) {
    final rounded = value.round(scale: 2);
    if (rounded > Decimal.zero) {
      return '+${formatDecimalIndian(rounded)}';
    }
    return formatDecimalIndian(rounded);
  }

  /// Formats a percentage value (e.g. `+1.45%` / `-0.80%` / `0.00%`).
  static String formatPercent(Decimal value, {bool showPlusSign = true}) {
    final rounded = value.round(scale: 2);
    final formatted = formatDecimalIndian(rounded);
    if (showPlusSign && rounded > Decimal.zero) {
      return '+$formatted%';
    }
    return '$formatted%';
  }

  static String formatOrderTimestamp(DateTime timestamp) {
    return _orderTimestampFormat.format(timestamp.toLocal());
  }

  static String formatShortTime(DateTime timestamp) {
    return _shortTimeFormat.format(timestamp.toLocal());
  }

  /// Applies Indian numbering grouping (`12,34,56,789`) to an unsigned digit string.
  static String _groupIndianDigits(String digits) {
    if (digits.length <= 3) return digits;
    final lastThree = digits.substring(digits.length - 3);
    final remaining = digits.substring(0, digits.length - 3);
    final buffer = StringBuffer();
    for (var i = 0; i < remaining.length; i++) {
      final posFromRight = remaining.length - i;
      buffer.write(remaining[i]);
      if (posFromRight > 1 && posFromRight.isOdd) {
        buffer.write(',');
      }
    }
    return '$buffer,$lastThree';
  }
}
