import 'package:decimal/decimal.dart';

import '../core/utils/money_utils.dart';

/// Cash wallet representation with exact Decimal balance.
class Wallet {
  const Wallet({
    required this.balance,
    required this.updatedAt,
  });

  final Decimal balance;
  final DateTime updatedAt;

  Wallet copyWith({
    Decimal? balance,
    DateTime? updatedAt,
  }) {
    return Wallet(
      balance: balance ?? this.balance,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'balance': balance.toString(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Wallet.fromJson(Map<String, dynamic> json, {Decimal? fallback}) {
    return Wallet(
      balance: MoneyUtils.parseDecimal(json['balance'], fallback: fallback),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
