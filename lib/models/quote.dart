import 'package:decimal/decimal.dart';

import '../core/utils/money_utils.dart';
import 'enums.dart';
import 'stock.dart';

/// Immutable reactive quote snapshot for a single symbol.
class Quote {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.previousClose,
    required this.change,
    required this.changePercent,
    required this.lastDirection,
    required this.sequence,
    required this.updatedAt,
  });

  final String symbol;
  final Decimal ltp;
  final Decimal previousClose;
  final Decimal change;
  final Decimal changePercent;
  final PriceDirection lastDirection;
  final int sequence;
  final DateTime updatedAt;

  factory Quote.initial(Stock stock) {
    return Quote(
      symbol: stock.symbol,
      ltp: stock.basePrice,
      previousClose: stock.basePrice,
      change: Decimal.zero,
      changePercent: Decimal.zero,
      lastDirection: PriceDirection.none,
      sequence: 0,
      updatedAt: DateTime.now(),
    );
  }

  Quote copyWith({
    Decimal? ltp,
    Decimal? previousClose,
    Decimal? change,
    Decimal? changePercent,
    PriceDirection? lastDirection,
    int? sequence,
    DateTime? updatedAt,
  }) {
    return Quote(
      symbol: symbol,
      ltp: ltp ?? this.ltp,
      previousClose: previousClose ?? this.previousClose,
      change: change ?? this.change,
      changePercent: changePercent ?? this.changePercent,
      lastDirection: lastDirection ?? this.lastDirection,
      sequence: sequence ?? this.sequence,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'ltp': ltp.toString(),
        'previousClose': previousClose.toString(),
        'change': change.toString(),
        'changePercent': changePercent.toString(),
        'lastDirection': lastDirection.name,
        'sequence': sequence,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Quote.fromJson(Map<String, dynamic> json) {
    final dirName = json['lastDirection']?.toString();
    final dir = PriceDirection.values.firstWhere(
      (e) => e.name == dirName,
      orElse: () => PriceDirection.none,
    );
    return Quote(
      symbol: (json['symbol'] ?? '').toString(),
      ltp: MoneyUtils.parseDecimal(json['ltp']),
      previousClose: MoneyUtils.parseDecimal(json['previousClose']),
      change: MoneyUtils.parseDecimal(json['change']),
      changePercent: MoneyUtils.parseDecimal(json['changePercent']),
      lastDirection: dir,
      sequence: (json['sequence'] as num?)?.toInt() ?? 0,
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
