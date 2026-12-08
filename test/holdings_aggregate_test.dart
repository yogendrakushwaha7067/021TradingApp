import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/utils/money_utils.dart';
import 'package:trading_app/models/enums.dart';
import 'package:trading_app/models/holding.dart';
import 'package:trading_app/modules/holdings/holdings_controller.dart';

void main() {
  group('HoldingsController aggregate & sorting', () {
    final holdings = [
      Holding(
        symbol: 'RELIANCE',
        quantity: 10,
        avgCost: Decimal.parse('2800.00'),
      ),
      Holding(
        symbol: 'TCS',
        quantity: 5,
        avgCost: Decimal.parse('4000.00'),
      ),
      Holding(
        symbol: 'ITC',
        quantity: 20,
        avgCost: Decimal.parse('420.00'),
      ),
    ];

    final ltps = {
      'RELIANCE': Decimal.parse('2950.00'), // +1500
      'TCS': Decimal.parse('3850.00'), // -750
      'ITC': Decimal.parse('445.00'), // +500
    };

    test('aggregate equals exact sum of individual rows', () {
      final agg = HoldingsController.computeAggregate(
        holdings: holdings,
        ltpLookup: (s) => ltps[s]!,
      );

      var expectedInvested = Decimal.zero;
      var expectedValue = Decimal.zero;
      var expectedPnl = Decimal.zero;

      for (final h in holdings) {
        final ltp = ltps[h.symbol]!;
        expectedInvested += h.investedValue;
        expectedValue += ltp * Decimal.fromInt(h.quantity);
        expectedPnl += MoneyUtils.calculatePnl(
          qty: h.quantity,
          avgCost: h.avgCost,
          ltp: ltp,
        );
      }

      expect(agg.totalInvested, expectedInvested); // 28000 + 20000 + 8400 = 56400
      expect(agg.currentValue, expectedValue); // 29500 + 19250 + 8900 = 57650
      expect(agg.totalPnl, expectedPnl); // +1250
      expect(agg.totalPnlPercent, Decimal.parse('2.22'));
    });

    test('sorts accurately by P&L, current value, and symbol', () {
      final byPnlDesc = HoldingsController.sortList(
        holdings: holdings,
        sortBy: HoldingsSortBy.pnl,
        ascending: false,
        ltpLookup: (s) => ltps[s]!,
      );
      expect(byPnlDesc.map((h) => h.symbol), ['RELIANCE', 'ITC', 'TCS']);

      final byValueDesc = HoldingsController.sortList(
        holdings: holdings,
        sortBy: HoldingsSortBy.currentValue,
        ascending: false,
        ltpLookup: (s) => ltps[s]!,
      );
      expect(byValueDesc.map((h) => h.symbol), ['RELIANCE', 'TCS', 'ITC']);

      final bySymbolAsc = HoldingsController.sortList(
        holdings: holdings,
        sortBy: HoldingsSortBy.symbol,
        ascending: true,
        ltpLookup: (s) => ltps[s]!,
      );
      expect(bySymbolAsc.map((h) => h.symbol), ['ITC', 'RELIANCE', 'TCS']);
    });
  });
}
