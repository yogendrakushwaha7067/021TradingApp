import 'dart:math';

import 'package:decimal/decimal.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/core/constants/stock_catalog.dart';
import 'package:trading_app/data/services/market_feed_service.dart';
import 'package:trading_app/models/enums.dart';

void main() {
  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('MarketFeedService', () {
    test('emits ticks at configured rate and changes rate live', () {
      fakeAsync((async) {
        final feed = MarketFeedService(
          random: Random(42),
          observeAppLifecycle: false,
          initialTickRate: 2,
        );
        feed.onInit();

        var relianceUpdates = 0;
        var tcsUpdates = 0;
        final w1 = ever(feed.quoteOf('RELIANCE'), (_) => relianceUpdates++);
        final w2 = ever(feed.quoteOf('TCS'), (_) => tcsUpdates++);

        // Advance 3 seconds at 2 ticks/sec => roughly 4..8 ticks per symbol.
        async.elapse(const Duration(seconds: 3));
        expect(relianceUpdates, inInclusiveRange(3, 9));
        expect(tcsUpdates, inInclusiveRange(3, 9));

        // Switch live to stress mode (10 ticks/sec/stock) without restarting.
        final beforeStress = relianceUpdates;
        feed.setTickRate(10);
        async.elapse(const Duration(seconds: 2));
        final deltaStress = relianceUpdates - beforeStress;
        expect(deltaStress, greaterThanOrEqualTo(12));

        w1.dispose();
        w2.dispose();
        feed.disposeFeed();
      });
    });

    test('prices stay strictly > 0 even over extended stress run', () {
      fakeAsync((async) {
        final feed = MarketFeedService(
          random: Random(7),
          observeAppLifecycle: false,
          initialTickRate: 10,
        );
        feed.onInit();

        async.elapse(const Duration(seconds: 20));
        for (final symbol in StockCatalog.symbols) {
          expect(feed.ltpOf(symbol) > Decimal.zero, isTrue);
          expect(feed.quoteOf(symbol).value.ltp, feed.ltpOf(symbol));
        }
        feed.disposeFeed();
      });
    });

    test('pause stops emissions and resume continues from latest price', () {
      fakeAsync((async) {
        final feed = MarketFeedService(
          random: Random(99),
          observeAppLifecycle: false,
          initialTickRate: 5,
        );
        feed.onInit();

        async.elapse(const Duration(seconds: 2));
        final priceAtPause = feed.ltpOf('INFY');
        final seqAtPause = feed.quoteOf('INFY').value.sequence;

        feed.pause();
        expect(feed.status.value, FeedStatus.paused);

        async.elapse(const Duration(seconds: 3));
        expect(feed.ltpOf('INFY'), priceAtPause);
        expect(feed.quoteOf('INFY').value.sequence, seqAtPause);

        feed.resume();
        expect(feed.status.value, FeedStatus.running);
        async.elapse(const Duration(seconds: 2));
        expect(feed.quoteOf('INFY').value.sequence, greaterThan(seqAtPause));

        feed.disposeFeed();
      });
    });

    test('per-symbol Rx independence (updating one symbol does not notify others)',
        () {
      final feed = MarketFeedService(
        observeAppLifecycle: false,
      );

      var tcsCount = 0;
      final worker = ever(feed.quoteOf('TCS'), (_) => tcsCount++);

      final currentReliance = feed.quoteOf('RELIANCE').value;
      feed.quoteOf('RELIANCE').value = currentReliance.copyWith(
        ltp: Decimal.parse('2950.00'),
        sequence: 99,
      );

      expect(tcsCount, 0);
      worker.dispose();
      feed.disposeFeed();
    });
  });
}
