import 'package:decimal/decimal.dart';

/// Exact Decimal math utilities for prices, quantities, averages, and P&L.
///
/// Rounding policy:
/// - Market prices and executed order prices are rounded to nearest tick (₹0.05).
/// - Order values (`qty * executedPrice`) are exact to 2 decimal places.
/// - Average cost (`avgCost`) is stored internally up to 6 decimal places using
///   [divideToScale] so repeated partial buys do not suffer cumulative rounding
///   drift; displayed values round to 2 decimal places.
/// - Percentages (`changePercent`, `pnlPercent`) are rounded to 2 decimal places.
abstract final class MoneyUtils {
  static final Decimal zero = Decimal.zero;
  static final Decimal hundred = Decimal.fromInt(100);
  static final Decimal defaultTick = Decimal.parse('0.05');

  /// Safely parses a [Decimal] from String, num, or Decimal.
  /// Returns [fallback] (or [Decimal.zero]) if corrupted/invalid.
  static Decimal parseDecimal(dynamic value, {Decimal? fallback}) {
    final safeFallback = fallback ?? Decimal.zero;
    if (value == null) return safeFallback;
    if (value is Decimal) return value;
    if (value is int) return Decimal.fromInt(value);
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return safeFallback;
      return Decimal.tryParse(trimmed) ?? safeFallback;
    }
    if (value is double) {
      if (value.isNaN || value.isInfinite) return safeFallback;
      return Decimal.tryParse(value.toString()) ?? safeFallback;
    }
    return safeFallback;
  }

  /// Rounds [value] to 2 decimal places using standard half-up rounding.
  static Decimal roundTo2(Decimal value) {
    return value.round(scale: 2);
  }

  /// Rounds [value] to the nearest multiple of [tickSize] (default ₹0.05)
  /// and clamps to at least [tickSize] so prices remain strictly positive.
  static Decimal roundToTick(Decimal value, {Decimal? tickSize}) {
    final tick = tickSize ?? defaultTick;
    if (value <= tick) return tick;
    final ratio = value / tick;
    final Decimal roundedSteps = ratio.toDecimal(scaleOnInfinitePrecision: 4).round();
    final Decimal result = roundedSteps * tick;
    return result < tick ? tick : result.round(scale: 2);
  }

  /// Divides [numerator] by [denominator] with exact [Rational] arithmetic,
  /// returning a [Decimal] capped at [scale] decimal places if non-terminating.
  /// Returns [Decimal.zero] when [denominator] is zero.
  static Decimal divideToScale(
    Decimal numerator,
    Decimal denominator, {
    int scale = 6,
  }) {
    if (denominator == Decimal.zero) return Decimal.zero;
    final rational = numerator / denominator;
    return rational.toDecimal(scaleOnInfinitePrecision: scale);
  }

  /// Computes weighted average cost on a BUY:
  /// `newAvg = (oldQty * oldAvg + buyQty * buyPrice) / (oldQty + buyQty)`.
  static Decimal calculateNewAvgCost({
    required int oldQty,
    required Decimal oldAvg,
    required int buyQty,
    required Decimal buyPrice,
  }) {
    final totalQty = oldQty + buyQty;
    if (totalQty <= 0) return Decimal.zero;
    final totalCost =
        (oldAvg * Decimal.fromInt(oldQty)) + (buyPrice * Decimal.fromInt(buyQty));
    return divideToScale(totalCost, Decimal.fromInt(totalQty), scale: 6);
  }

  /// Computes unrealized P&L: `(ltp - avgCost) * qty`.
  static Decimal calculatePnl({
    required int qty,
    required Decimal avgCost,
    required Decimal ltp,
  }) {
    if (qty <= 0) return Decimal.zero;
    return (ltp - avgCost) * Decimal.fromInt(qty);
  }

  /// Computes P&L %: `(pnl / invested) * 100`, guarded against zero invested.
  static Decimal calculatePnlPercent({
    required Decimal pnl,
    required Decimal invested,
  }) {
    if (invested <= Decimal.zero) return Decimal.zero;
    return roundTo2(divideToScale(pnl * hundred, invested, scale: 4));
  }

  /// Computes price change % vs [previousClose], guarded against zero.
  static Decimal calculatePercentChange({
    required Decimal change,
    required Decimal previousClose,
  }) {
    if (previousClose <= Decimal.zero) return Decimal.zero;
    return roundTo2(divideToScale(change * hundred, previousClose, scale: 4));
  }
}
