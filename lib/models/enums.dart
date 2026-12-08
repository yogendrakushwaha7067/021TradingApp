enum PriceDirection { up, down, none }

enum OrderSide {
  buy,
  sell;

  String get label => this == OrderSide.buy ? 'BUY' : 'SELL';

  static OrderSide? tryParse(String? value) {
    if (value == null) return null;
    for (final side in OrderSide.values) {
      if (side.name.toLowerCase() == value.toLowerCase()) return side;
    }
    return null;
  }
}

enum OrderStatus {
  executed,
  rejected;

  String get label => this == OrderStatus.executed ? 'EXECUTED' : 'REJECTED';

  static OrderStatus tryParse(String? value) {
    if (value == null) return OrderStatus.executed;
    for (final status in OrderStatus.values) {
      if (status.name.toLowerCase() == value.toLowerCase()) return status;
    }
    return OrderStatus.executed;
  }
}

enum FeedStatus { running, paused }

enum HoldingsSortBy { pnl, symbol, currentValue }
