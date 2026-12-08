import 'package:decimal/decimal.dart';

import '../core/utils/money_utils.dart';
import 'enums.dart';

/// Persisted order record (all monetary values stored as Decimal strings).
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.executedPrice,
    required this.totalValue,
    required this.timestamp,
    required this.status,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final Decimal executedPrice;
  final Decimal totalValue;
  final DateTime timestamp;
  final OrderStatus status;

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'executedPrice': executedPrice.toString(),
        'totalValue': totalValue.toString(),
        'timestamp': timestamp.toIso8601String(),
        'status': status.name,
      };

  static Order? tryFromJson(dynamic raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final id = json['id']?.toString();
    final symbol = json['symbol']?.toString();
    final side = OrderSide.tryParse(json['side']?.toString());
    final qty = (json['quantity'] as num?)?.toInt();
    if (id == null ||
        id.isEmpty ||
        symbol == null ||
        symbol.isEmpty ||
        side == null ||
        qty == null ||
        qty <= 0) {
      return null;
    }

    final executedPrice = MoneyUtils.parseDecimal(json['executedPrice']);
    final totalValue = MoneyUtils.parseDecimal(json['totalValue']);
    if (executedPrice <= Decimal.zero) return null;

    return Order(
      id: id,
      symbol: symbol,
      side: side,
      quantity: qty,
      executedPrice: executedPrice,
      totalValue: totalValue > Decimal.zero
          ? totalValue
          : executedPrice * Decimal.fromInt(qty),
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      status: OrderStatus.tryParse(json['status']?.toString()),
    );
  }

  factory Order.fromJson(Map<String, dynamic> json) {
    final parsed = tryFromJson(json);
    if (parsed == null) {
      throw const FormatException('Invalid Order JSON');
    }
    return parsed;
  }
}
