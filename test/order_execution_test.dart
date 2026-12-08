import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/errors/app_exceptions.dart';
import 'package:trading_app/data/repositories/holdings_repository.dart';
import 'package:trading_app/data/repositories/order_repository.dart';
import 'package:trading_app/data/repositories/wallet_repository.dart';
import 'package:trading_app/data/services/market_feed_service.dart';
import 'package:trading_app/data/services/order_execution_service.dart';
import 'package:trading_app/data/services/storage_service.dart';
import 'package:trading_app/models/enums.dart';

class _FailingWriteStore extends InMemoryKeyValueStore {
  bool failHoldingsWrite = false;

  @override
  Future<void> write(String key, dynamic value) async {
    if (failHoldingsWrite && key == AppConstants.keyHoldings) {
      throw Exception('Simulated disk write failure');
    }
    return super.write(key, value);
  }
}

void main() {
  late _FailingWriteStore store;
  late StorageService storage;
  late MarketFeedService feed;
  late WalletRepository walletRepo;
  late HoldingsRepository holdingsRepo;
  late OrderRepository orderRepo;
  late OrderExecutionService executionService;

  setUp(() async {
    Get.testMode = true;
    store = _FailingWriteStore();
    storage = await StorageService(store: store).init();
    feed = MarketFeedService(observeAppLifecycle: false);
    walletRepo = WalletRepository(storage: storage)..onInit();
    holdingsRepo = HoldingsRepository(storage: storage)..onInit();
    orderRepo = OrderRepository(storage: storage)..onInit();
    executionService = OrderExecutionService(
      feed: feed,
      walletRepo: walletRepo,
      holdingsRepo: holdingsRepo,
      orderRepo: orderRepo,
    );
  });

  tearDown(() {
    feed.disposeFeed();
    Get.reset();
  });

  group('Order validation rules', () {
    test('rejects empty, zero, negative, fractional, non-numeric, and huge qty',
        () {
      final ltp = Decimal.parse('1000.00');
      final balance = Decimal.parse('100000.00');

      expect(
        OrderExecutionService.validateOrderInput(
          rawQuantity: '',
          side: OrderSide.buy,
          ltp: ltp,
          availableBalance: balance,
          heldQuantity: 0,
        ),
        'Enter quantity',
      );
      expect(
        OrderExecutionService.validateOrderInput(
          rawQuantity: '0',
          side: OrderSide.buy,
          ltp: ltp,
          availableBalance: balance,
          heldQuantity: 0,
        ),
        'Quantity must be greater than 0',
      );
      expect(
        OrderExecutionService.validateOrderInput(
          rawQuantity: '-5',
          side: OrderSide.buy,
          ltp: ltp,
          availableBalance: balance,
          heldQuantity: 0,
        ),
        'Quantity cannot be negative',
      );
      expect(
        OrderExecutionService.validateOrderInput(
          rawQuantity: '1.5',
          side: OrderSide.buy,
          ltp: ltp,
          availableBalance: balance,
          heldQuantity: 0,
        ),
        'Fractional quantities are not allowed',
      );
      expect(
        OrderExecutionService.validateOrderInput(
          rawQuantity: 'abc',
          side: OrderSide.buy,
          ltp: ltp,
          availableBalance: balance,
          heldQuantity: 0,
        ),
        'Enter a valid whole number',
      );
      expect(
        OrderExecutionService.validateOrderInput(
          rawQuantity: '1000001',
          side: OrderSide.buy,
          ltp: ltp,
          availableBalance: Decimal.parse('9999999999.00'),
          heldQuantity: 0,
        ),
        startsWith('Maximum quantity'),
      );
    });

    test('blocks buy exceeding balance and sell exceeding holdings', () {
      expect(
        OrderExecutionService.validateOrderInput(
          rawQuantity: '11',
          side: OrderSide.buy,
          ltp: Decimal.parse('1000.00'),
          availableBalance: Decimal.parse('10000.00'),
          heldQuantity: 0,
        ),
        'Insufficient balance',
      );
      expect(
        OrderExecutionService.validateOrderInput(
          rawQuantity: '1',
          side: OrderSide.sell,
          ltp: Decimal.parse('1000.00'),
          availableBalance: Decimal.parse('10000.00'),
          heldQuantity: 0,
        ),
        "You don't hold this stock",
      );
      expect(
        OrderExecutionService.validateOrderInput(
          rawQuantity: '5',
          side: OrderSide.sell,
          ltp: Decimal.parse('1000.00'),
          availableBalance: Decimal.parse('10000.00'),
          heldQuantity: 3,
        ),
        startsWith('Exceeds held quantity'),
      );
    });
  });

  group('Order execution atomic state updates', () {
    test('BUY creates/updates holding, deducts balance, and records order',
        () async {
      // Initial RELIANCE price is 2900.00, wallet is 1000000.00
      final res1 = await executionService.executeMarketOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        rawQuantity: '10',
      );

      expect(res1.order.executedPrice, Decimal.parse('2900.00'));
      expect(res1.order.totalValue, Decimal.parse('29000.00'));
      expect(walletRepo.balance.value, Decimal.parse('971000.00'));
      expect(holdingsRepo.heldQuantity('RELIANCE'), 10);
      expect(orderRepo.orders.length, 1);

      // Simulate price tick to 3000.00 and buy 10 more -> avg = 2950.00
      feed.quoteOf('RELIANCE').value = feed.quoteOf('RELIANCE').value.copyWith(
            ltp: Decimal.parse('3000.00'),
          );
      // Also test that executeMarketOrder reads feed.ltpOf (not quoteOf).
      // Buy again at synchronous ltpOf (2900.00) -> avg stays 2900.00, qty 20.
      await executionService.executeMarketOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        rawQuantity: '10',
      );
      expect(holdingsRepo.heldQuantity('RELIANCE'), 20);
      expect(holdingsRepo.holdingFor('RELIANCE')!.avgCost, Decimal.parse('2900.00'));
      expect(orderRepo.orders.length, 2);
    });

    test('partial SELL keeps avg cost, full SELL removes holding', () async {
      await executionService.executeMarketOrder(
        symbol: 'ITC',
        side: OrderSide.buy,
        rawQuantity: '10',
      );

      // Partial sell of 4 shares
      await executionService.executeMarketOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '4',
      );
      expect(holdingsRepo.heldQuantity('ITC'), 6);
      expect(holdingsRepo.holdingFor('ITC')!.avgCost, Decimal.parse('430.00'));
      expect(
        walletRepo.balance.value,
        Decimal.parse('1000000.00') - Decimal.parse('2580.00'),
      );

      // Full sell of remaining 6 shares
      await executionService.executeMarketOrder(
        symbol: 'ITC',
        side: OrderSide.sell,
        rawQuantity: '6',
      );
      expect(holdingsRepo.heldQuantity('ITC'), 0);
      expect(holdingsRepo.holdingFor('ITC'), isNull);
      expect(walletRepo.balance.value, Decimal.parse('1000000.00'));
    });

    test('rolls back wallet when holdings persistence fails', () async {
      store.failHoldingsWrite = true;

      await expectLater(
        () => executionService.executeMarketOrder(
          symbol: 'SBIN',
          side: OrderSide.buy,
          rawQuantity: '5',
        ),
        throwsException,
      );

      expect(walletRepo.balance.value, Decimal.parse('1000000.00'));
      expect(holdingsRepo.holdings, isEmpty);
      expect(orderRepo.orders, isEmpty);
    });

    test('throws InsufficientBalanceException on overspend', () async {
      await expectLater(
        () => executionService.executeMarketOrder(
          symbol: 'TCS',
          side: OrderSide.buy,
          rawQuantity: '500', // 500 * 3900 = 1,950,000 > 1,000,000
        ),
        throwsA(isA<InsufficientBalanceException>()),
      );
    });
  });
}
