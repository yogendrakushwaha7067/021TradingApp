import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/utils/formatters.dart';
import 'package:trading_app/core/utils/money_utils.dart';

void main() {
  group('MoneyUtils & AppFormatters', () {
    test('avoids floating point drift on 0.1 + 0.2', () {
      final a = Decimal.parse('0.1');
      final b = Decimal.parse('0.2');
      expect(a + b, Decimal.parse('0.3'));
      expect(AppFormatters.formatInr(a + b), '₹0.30');
    });

    test('rounds prices to 0.05 ticks and clamps strictly > 0', () {
      expect(
        MoneyUtils.roundToTick(Decimal.parse('2900.03')),
        Decimal.parse('2900.05'),
      );
      expect(
        MoneyUtils.roundToTick(Decimal.parse('2900.02')),
        Decimal.parse('2900.00'),
      );
      expect(
        MoneyUtils.roundToTick(Decimal.parse('-5.00')),
        Decimal.parse('0.05'),
      );
      expect(
        MoneyUtils.roundToTick(Decimal.zero),
        Decimal.parse('0.05'),
      );
    });

    test('calculates weighted average cost accurately across multiple buys', () {
      // Buy 2 @ 100.00, then buy 1 @ 101.00 => (200 + 101) / 3 = 100.333333
      final avgAfterSecondBuy = MoneyUtils.calculateNewAvgCost(
        oldQty: 2,
        oldAvg: Decimal.parse('100.00'),
        buyQty: 1,
        buyPrice: Decimal.parse('101.00'),
      );
      expect(avgAfterSecondBuy, Decimal.parse('100.333333'));
      expect(MoneyUtils.roundTo2(avgAfterSecondBuy), Decimal.parse('100.33'));

      // Buy 3 more @ 103.00 => exact average should remain exact
      final avgAfterThirdBuy = MoneyUtils.calculateNewAvgCost(
        oldQty: 3,
        oldAvg: Decimal.parse('100.50'),
        buyQty: 3,
        buyPrice: Decimal.parse('102.50'),
      );
      expect(avgAfterThirdBuy, Decimal.parse('101.5'));
    });

    test('calculates P&L and P&L % with zero-invested guard', () {
      final pnl = MoneyUtils.calculatePnl(
        qty: 10,
        avgCost: Decimal.parse('1500.00'),
        ltp: Decimal.parse('1575.50'),
      );
      expect(pnl, Decimal.parse('755.00'));

      final pnlPct = MoneyUtils.calculatePnlPercent(
        pnl: pnl,
        invested: Decimal.parse('15000.00'),
      );
      expect(pnlPct, Decimal.parse('5.03'));

      expect(
        MoneyUtils.calculatePnlPercent(
          pnl: Decimal.parse('100.00'),
          invested: Decimal.zero,
        ),
        Decimal.zero,
      );
    });

    test('formats Indian currency grouping accurately', () {
      expect(
        AppFormatters.formatInr(Decimal.parse('1000000.00')),
        '₹10,00,000.00',
      );
      expect(
        AppFormatters.formatInr(Decimal.parse('-2450.5'), showPlusSign: true),
        '-₹2,450.50',
      );
      expect(
        AppFormatters.formatInr(Decimal.parse('2450.5'), showPlusSign: true),
        '+₹2,450.50',
      );
    });
  });
}
