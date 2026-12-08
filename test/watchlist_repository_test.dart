import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/core/constants/app_constants.dart';
import 'package:trading_app/core/errors/app_exceptions.dart';
import 'package:trading_app/data/repositories/watchlist_repository.dart';
import 'package:trading_app/data/services/storage_service.dart';

void main() {
  late InMemoryKeyValueStore store;
  late StorageService storage;

  setUp(() async {
    Get.testMode = true;
    store = InMemoryKeyValueStore();
    storage = await StorageService(store: store).init();
  });

  tearDown(() {
    Get.reset();
  });

  group('WatchlistRepository', () {
    test('seeds Watchlist 1 on first launch and persists CRUD + reorder',
        () async {
      final repo1 = WatchlistRepository(storage: storage)..onInit();
      expect(repo1.watchlists.length, 1);
      expect(repo1.watchlists.first.name, AppConstants.defaultWatchlistName);

      // Create second watchlist and reject duplicates case-insensitively.
      final created = await repo1.createWatchlist('  Banking  ');
      expect(created.name, 'Banking');
      expect(
        () => repo1.createWatchlist('banking'),
        throwsA(isA<WatchlistValidationException>()),
      );
      expect(
        () => repo1.createWatchlist('   '),
        throwsA(isA<WatchlistValidationException>()),
      );

      // Add stocks, reorder, remove, rename.
      await repo1.addStocks(created.id, ['SBIN', 'ICICIBANK', 'AXISBANK']);
      await repo1.reorderStock(created.id, 0, 3); // moves SBIN to end
      await repo1.renameWatchlist(created.id, 'Bank Picks');

      // Re-instantiate repository from same storage to verify round-trip.
      final repo2 = WatchlistRepository(storage: storage)..onInit();
      expect(repo2.watchlists.length, 2);
      final loaded = repo2.watchlists.firstWhere((w) => w.id == created.id);
      expect(loaded.name, 'Bank Picks');
      expect(loaded.symbols, ['ICICIBANK', 'AXISBANK', 'SBIN']);

      await repo2.removeStock(created.id, 'AXISBANK');
      expect(
        repo2.watchlists.firstWhere((w) => w.id == created.id).symbols,
        ['ICICIBANK', 'SBIN'],
      );
    });

    test('zero watchlists persists across restart without re-seeding', () async {
      final repo1 = WatchlistRepository(storage: storage)..onInit();
      final id = repo1.watchlists.first.id;
      await repo1.deleteWatchlist(id);
      expect(repo1.watchlists, isEmpty);

      final repo2 = WatchlistRepository(storage: storage)..onInit();
      expect(repo2.watchlists, isEmpty);
      expect(repo2.activeWatchlist, isNull);
    });

    test('ignores corrupted entries and unknown symbols safely', () async {
      await store.write(AppConstants.keySeededWatchlist, true);
      await store.write(
        AppConstants.keyWatchlists,
        '[{"id":"wl_1","name":"Custom","symbols":["RELIANCE","FAKECOIN","TCS"]},{"bad":true}]',
      );

      final repo = WatchlistRepository(storage: storage)..onInit();
      expect(repo.watchlists.length, 1);
      expect(repo.watchlists.first.symbols, ['RELIANCE', 'TCS']);
    });
  });
}
