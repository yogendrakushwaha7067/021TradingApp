import 'package:decimal/decimal.dart';

import '../core/utils/money_utils.dart';

/// Persisted equity holding with exact integer quantity and Decimal avg cost.
class Holding {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.avgCost,
  });

  final String symbol;
  final int quantity;
  final Decimal avgCost;

  /// Total cost basis (`quantity * avgCost`).
  Decimal get investedValue => avgCost * Decimal.fromInt(quantity);

  Holding copyWith({
    int? quantity,
    Decimal? avgCost,
  }) {
    return Holding(
      symbol: symbol,
      quantity: quantity ?? this.quantity,
      avgCost: avgCost ?? this.avgCost,
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'avgCost': avgCost.toString(),
      };

  static Holding? tryFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final symbol = json['symbol']?.toString();
    final qty = (json['quantity'] as num?)?.toInt();
    final avgCost = MoneyUtils.parseDecimal(json['avgCost']);
    if (symbol == null ||
        symbol.isEmpty ||
        qty == null ||
        qty <= 0 ||
        avgCost <= Decimal.zero) {
      return null;
    }
    return Holding(symbol: symbol, quantity: qty, avgCost: avgCost);
  }

  factory Holding.fromJson(Map<String, dynamic> json) {
    final parsed = tryFromJson(json);
    if (parsed == null) {
      throw const FormatException('Invalid Holding JSON');
    }
    return parsed;
  }
}
