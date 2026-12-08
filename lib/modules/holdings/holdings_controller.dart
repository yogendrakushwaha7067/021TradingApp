import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/money_utils.dart';
import '../../data/repositories/holdings_repository.dart';
import '../../data/services/market_feed_service.dart';
import '../../models/enums.dart';
import '../../models/holding.dart';
import '../../models/tick.dart';

/// Immutable portfolio aggregate computed from exact [Decimal] math.
class HoldingsAggregate {
  const HoldingsAggregate({
    required this.totalInvested,
    required this.currentValue,
    required this.totalPnl,
    required this.totalPnlPercent,
  });

  final Decimal totalInvested;
  final Decimal currentValue;
  final Decimal totalPnl;
  final Decimal totalPnlPercent;

  static final empty = HoldingsAggregate(
    totalInvested: Decimal.zero,
    currentValue: Decimal.zero,
    totalPnl: Decimal.zero,
    totalPnlPercent: Decimal.zero,
  );
}

class HoldingsController extends GetxController {
  HoldingsController({
    HoldingsRepository? holdingsRepo,
    MarketFeedService? feed,
    VoidCallback? onExploreStocks,
  })  : _holdingsRepo = holdingsRepo ?? Get.find<HoldingsRepository>(),
        _feed = feed ?? Get.find<MarketFeedService>(),
        _onExploreStocks = onExploreStocks;

  final HoldingsRepository _holdingsRepo;
  final MarketFeedService _feed;
  VoidCallback? _onExploreStocks;

  final Rx<HoldingsSortBy> sortBy = HoldingsSortBy.pnl.obs;
  final RxBool sortAscending = false.obs;
  final RxList<Holding> sortedHoldings = <Holding>[].obs;

  Worker? _holdingsWorker;
  StreamSubscription<Tick>? _tickSubscription;
  Timer? _resortTimer;
  bool _dirtySinceLastSort = false;
  bool _isUserScrolling = false;

  MarketFeedService get feed => _feed;
  HoldingsRepository get holdingsRepo => _holdingsRepo;

  void attachExploreCallback(VoidCallback callback) {
    _onExploreStocks = callback;
  }

  void exploreStocks() {
    if (_onExploreStocks != null) {
      _onExploreStocks!();
    } else {
      Get.toNamed(AppRoutes.orderTicket);
    }
  }

  @override
  void onInit() {
    super.onInit();
    _recomputeOrder(force: true);

    _holdingsWorker = ever<List<Holding>>(_holdingsRepo.holdings, (_) {
      _recomputeOrder(force: true);
    });

    _tickSubscription = _feed.tickStream.listen((tick) {
      if (sortBy.value == HoldingsSortBy.symbol) return;
      if (_holdingsRepo.holdingFor(tick.symbol) == null) return;
      _dirtySinceLastSort = true;
    });

    _resortTimer = Timer.periodic(AppConstants.holdingsSortThrottle, (_) {
      if (!_dirtySinceLastSort || _isUserScrolling) return;
      _dirtySinceLastSort = false;
      _recomputeOrder(force: false);
    });
  }

  void setUserScrolling(bool scrolling) {
    _isUserScrolling = scrolling;
  }

  void setSortBy(HoldingsSortBy next) {
    if (sortBy.value == next) {
      toggleDirection();
      return;
    }
    sortBy.value = next;
    // Symbol defaults ascending; numeric P&L / Value default descending.
    sortAscending.value = next == HoldingsSortBy.symbol;
    _recomputeOrder(force: true);
  }

  void toggleDirection() {
    sortAscending.value = !sortAscending.value;
    _recomputeOrder(force: true);
  }

  void openOrderTicket(String symbol) {
    Get.toNamed(
      AppRoutes.orderTicket,
      arguments: {'symbol': symbol},
    );
  }

  void _recomputeOrder({required bool force}) {
    final next = sortList(
      holdings: _holdingsRepo.holdings,
      sortBy: sortBy.value,
      ascending: sortAscending.value,
      ltpLookup: (symbol) => _feed.quoteOf(symbol).value.ltp,
    );

    if (!force && _sameOrder(sortedHoldings, next)) {
      return;
    }
    sortedHoldings.assignAll(next);
  }

  bool _sameOrder(List<Holding> a, List<Holding> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].symbol != b[i].symbol || a[i].quantity != b[i].quantity) {
        return false;
      }
    }
    return true;
  }

  /// Pure deterministic sort helper (used by controller and unit tests).
  static List<Holding> sortList({
    required List<Holding> holdings,
    required HoldingsSortBy sortBy,
    required bool ascending,
    required Decimal Function(String symbol) ltpLookup,
  }) {
    final copy = List<Holding>.from(holdings);
    copy.sort((a, b) {
      int cmp;
      switch (sortBy) {
        case HoldingsSortBy.symbol:
          cmp = a.symbol.compareTo(b.symbol);
        case HoldingsSortBy.currentValue:
          final valA = ltpLookup(a.symbol) * Decimal.fromInt(a.quantity);
          final valB = ltpLookup(b.symbol) * Decimal.fromInt(b.quantity);
          cmp = valA.compareTo(valB);
        case HoldingsSortBy.pnl:
          final pnlA = MoneyUtils.calculatePnl(
            qty: a.quantity,
            avgCost: a.avgCost,
            ltp: ltpLookup(a.symbol),
          );
          final pnlB = MoneyUtils.calculatePnl(
            qty: b.quantity,
            avgCost: b.avgCost,
            ltp: ltpLookup(b.symbol),
          );
          cmp = pnlA.compareTo(pnlB);
      }
      if (cmp == 0) {
        cmp = a.symbol.compareTo(b.symbol);
      }
      return ascending ? cmp : -cmp;
    });
    return copy;
  }

  /// Computes exact aggregate portfolio totals matching the sum of all rows.
  static HoldingsAggregate computeAggregate({
    required List<Holding> holdings,
    required Decimal Function(String symbol) ltpLookup,
  }) {
    if (holdings.isEmpty) return HoldingsAggregate.empty;

    var totalInvested = Decimal.zero;
    var currentValue = Decimal.zero;
    var totalPnl = Decimal.zero;

    for (final h in holdings) {
      final ltp = ltpLookup(h.symbol);
      final qtyDec = Decimal.fromInt(h.quantity);
      final invested = h.avgCost * qtyDec;
      final rowValue = ltp * qtyDec;
      final rowPnl = MoneyUtils.calculatePnl(
        qty: h.quantity,
        avgCost: h.avgCost,
        ltp: ltp,
      );

      totalInvested += invested;
      currentValue += rowValue;
      totalPnl += rowPnl;
    }

    final totalPnlPct = MoneyUtils.calculatePnlPercent(
      pnl: totalPnl,
      invested: totalInvested,
    );

    return HoldingsAggregate(
      totalInvested: totalInvested,
      currentValue: currentValue,
      totalPnl: totalPnl,
      totalPnlPercent: totalPnlPct,
    );
  }

  @override
  void onClose() {
    _holdingsWorker?.dispose();
    _tickSubscription?.cancel();
    _resortTimer?.cancel();
    super.onClose();
  }
}
