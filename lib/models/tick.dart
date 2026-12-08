import 'package:decimal/decimal.dart';

import '../core/utils/money_utils.dart';
import 'enums.dart';

/// Single market tick emitted by [MarketFeedService].
class Tick {
  const Tick({
    required this.symbol,
    required this.price,
    required this.previousPrice,
    required this.direction,
    required this.sequence,
    required this.timestamp,
  });

  final String symbol;
  final Decimal price;
  final Decimal previousPrice;
  final PriceDirection direction;
  final int sequence;
  final DateTime timestamp;

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'price': price.toString(),
        'previousPrice': previousPrice.toString(),
        'direction': direction.name,
        'sequence': sequence,
        'timestamp': timestamp.toIso8601String(),
      };

  factory Tick.fromJson(Map<String, dynamic> json) {
    final dirName = json['direction']?.toString();
    final dir = PriceDirection.values.firstWhere(
      (e) => e.name == dirName,
      orElse: () => PriceDirection.none,
    );
    return Tick(
      symbol: (json['symbol'] ?? '').toString(),
      price: MoneyUtils.parseDecimal(json['price']),
      previousPrice: MoneyUtils.parseDecimal(json['previousPrice']),
      direction: dir,
      sequence: (json['sequence'] as num?)?.toInt() ?? 0,
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
