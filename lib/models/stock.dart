import 'package:decimal/decimal.dart';

import '../core/utils/money_utils.dart';

/// Static security metadata for a tradable equity.
class Stock {
  const Stock({
    required this.symbol,
    required this.name,
    required this.exchange,
    required this.sector,
    required this.basePrice,
  });

  final String symbol;
  final String name;
  final String exchange;
  final String sector;
  final Decimal basePrice;

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'name': name,
        'exchange': exchange,
        'sector': sector,
        'basePrice': basePrice.toString(),
      };

  factory Stock.fromJson(Map<String, dynamic> json) {
    return Stock(
      symbol: (json['symbol'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      exchange: (json['exchange'] ?? 'NSE').toString(),
      sector: (json['sector'] ?? '').toString(),
      basePrice: MoneyUtils.parseDecimal(json['basePrice']),
    );
  }
}
