import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:trading_app/app/routes/app_pages.dart';
import 'package:trading_app/app/routes/app_routes.dart';
import 'package:trading_app/app/theme/app_theme.dart';
import 'package:trading_app/data/repositories/holdings_repository.dart';
import 'package:trading_app/data/repositories/order_repository.dart';
import 'package:trading_app/data/repositories/wallet_repository.dart';
import 'package:trading_app/data/repositories/watchlist_repository.dart';
import 'package:trading_app/data/services/market_feed_service.dart';
import 'package:trading_app/data/services/order_execution_service.dart';
import 'package:trading_app/data/services/storage_service.dart';
import 'package:trading_app/models/enums.dart';
import 'package:trading_app/modules/holdings/holdings_controller.dart';
import 'package:trading_app/modules/holdings/holdings_view.dart';
import 'package:trading_app/modules/live_prices/live_prices_controller.dart';
import 'package:trading_app/modules/live_prices/live_prices_view.dart';
import 'package:trading_app/modules/order_ticket/order_ticket_controller.dart';
import 'package:trading_app/modules/order_ticket/order_ticket_view.dart';
import 'package:trading_app/modules/orders/orders_controller.dart';
import 'package:trading_app/modules/orders/orders_view.dart';
import 'package:trading_app/modules/watchlist/watchlist_controller.dart';
import 'package:trading_app/modules/watchlist/watchlist_view.dart';

Future<MarketFeedService> _setupTestDependencies({
  bool autoStartFeed = false,
}) async {
  Get.testMode = true;
  final store = InMemoryKeyValueStore();
  final storage = await StorageService(store: store).init();
  final feed = MarketFeedService(
    observeAppLifecycle: false,
    autoStart: autoStartFeed,
  );

  Get.put<StorageService>(storage, permanent: true);
  Get.put<MarketFeedService>(feed, permanent: true);
  Get.put<WalletRepository>(WalletRepository(storage: storage), permanent: true);
  Get.put<HoldingsRepository>(
    HoldingsRepository(storage: storage),
    permanent: true,
  );
  Get.put<OrderRepository>(OrderRepository(storage: storage), permanent: true);
  Get.put<WatchlistRepository>(
    WatchlistRepository(storage: storage),
    permanent: true,
  );
  Get.put<OrderExecutionService>(OrderExecutionService(), permanent: true);
  return feed;
}

Future<void> _cleanupTestGetX(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  if (Get.isRegistered<MarketFeedService>()) {
    Get.find<MarketFeedService>().disposeFeed();
  }
  Get.deleteAll(force: true);
  Get.reset();
}

void main() {
  testWidgets('HoldingsView and OrdersView show friendly empty states',
      (tester) async {
    await _setupTestDependencies();
    Get.put(HoldingsController());
    Get.put(OrdersController());

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(body: HoldingsView()),
      ),
    );
    expect(find.text('No holdings yet'), findsOneWidget);
    expect(find.text('Explore stocks'), findsOneWidget);

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(body: OrdersView()),
      ),
    );
    expect(find.text('No orders yet'), findsOneWidget);
    expect(find.text('Place Order'), findsOneWidget);

    await _cleanupTestGetX(tester);
  });

  testWidgets('OrderTicketView displays inline validation errors & disables submit',
      (tester) async {
    await _setupTestDependencies();
    Get.put(OrderTicketController());

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.lightTheme,
        getPages: AppPages.pages,
        home: const OrderTicketView(),
      ),
    );

    // Empty initially
    expect(find.text('Enter quantity'), findsOneWidget);
    final submitFinder = find.byType(FilledButton);
    expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);

    // Zero quantity
    await tester.enterText(find.byType(TextField), '0');
    await tester.pump();
    expect(find.text('Quantity must be greater than 0'), findsOneWidget);
    expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);

    // Exceeds ₹10,00,000 balance (RELIANCE @ 2900 -> 1000 shares = 29,00,000)
    await tester.enterText(find.byType(TextField), '1000');
    await tester.pump();
    expect(find.text('Insufficient balance'), findsOneWidget);
    expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);

    // Switch to SELL when not held
    await tester.tap(find.text('SELL'));
    await tester.pump();
    expect(find.text("You don't hold this stock"), findsOneWidget);
    expect(tester.widget<FilledButton>(submitFinder).onPressed, isNull);

    // Switch back to BUY with valid qty 2 -> enabled
    await tester.tap(find.text('BUY'));
    await tester.enterText(find.byType(TextField), '2');
    await tester.pump();
    expect(tester.widget<FilledButton>(submitFinder).onPressed, isNotNull);

    await _cleanupTestGetX(tester);
  });

  testWidgets('LivePricesView reflects updated price after navigating away and back',
      (tester) async {
    final feed = await _setupTestDependencies();
    Get.put(LivePricesController());

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.lightTheme,
        initialRoute: '/live',
        getPages: [
          GetPage(
            name: '/live',
            page: () => const Scaffold(body: LivePricesView()),
          ),
          GetPage(
            name: AppRoutes.orderTicket,
            page: () => const Scaffold(body: Text('Ticket Placeholder')),
          ),
        ],
      ),
    );

    expect(find.text('₹2,900.00'), findsOneWidget);

    // Navigate away and simulate tick while off-screen.
    Get.toNamed(AppRoutes.orderTicket);
    await tester.pumpAndSettle();
    expect(find.text('Ticket Placeholder'), findsOneWidget);

    final prev = feed.quoteOf('RELIANCE').value;
    feed.quoteOf('RELIANCE').value = prev.copyWith(
      ltp: Decimal.parse('2945.50'),
      sequence: prev.sequence + 1,
      lastDirection: PriceDirection.up,
    );

    // Navigate back and verify live price is current (not stale).
    Get.back();
    await tester.pumpAndSettle();
    expect(find.text('₹2,945.50'), findsOneWidget);

    await _cleanupTestGetX(tester);
  });

  testWidgets('WatchlistView create dialog closes cleanly without controller disposal error',
      (tester) async {
    await _setupTestDependencies();
    Get.put(WatchlistController());

    await tester.pumpWidget(
      GetMaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(body: WatchlistView()),
      ),
    );

    await tester.tap(find.text('New'));
    await tester.pumpAndSettle();

    expect(find.text('New Watchlist'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Banking');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(find.text('Banking (0)'), findsOneWidget);

    await _cleanupTestGetX(tester);
  });
}
