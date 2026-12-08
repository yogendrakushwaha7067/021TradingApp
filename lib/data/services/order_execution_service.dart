import 'package:decimal/decimal.dart';
import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/money_utils.dart';
import '../../models/enums.dart';
import '../../models/holding.dart';
import '../../models/order.dart';
import '../repositories/holdings_repository.dart';
import '../repositories/order_repository.dart';
import '../repositories/wallet_repository.dart';
import 'market_feed_service.dart';

/// Result returned after a successful atomic order execution.
class OrderExecutionResult {
  const OrderExecutionResult({
    required this.order,
    required this.newBalance,
  });

  final Order order;
  final Decimal newBalance;
}

/// Pure validation & atomic execution engine for simulated MARKET orders.
class OrderExecutionService extends GetxService {
  OrderExecutionService({
    MarketFeedService? feed,
    WalletRepository? walletRepo,
    HoldingsRepository? holdingsRepo,
    OrderRepository? orderRepo,
  })  : _feed = feed ?? Get.find<MarketFeedService>(),
        _walletRepo = walletRepo ?? Get.find<WalletRepository>(),
        _holdingsRepo = holdingsRepo ?? Get.find<HoldingsRepository>(),
        _orderRepo = orderRepo ?? Get.find<OrderRepository>();

  final MarketFeedService _feed;
  final WalletRepository _walletRepo;
  final HoldingsRepository _holdingsRepo;
  final OrderRepository _orderRepo;

  /// Validates raw quantity string & business rules. Returns `null` when valid.
  static String? validateOrderInput({
    required String rawQuantity,
    required OrderSide side,
    required Decimal ltp,
    required Decimal availableBalance,
    required int heldQuantity,
  }) {
    final trimmed = rawQuantity.trim();
    if (trimmed.isEmpty) {
      return 'Enter quantity';
    }
    if (trimmed.startsWith('-')) {
      return 'Quantity cannot be negative';
    }
    if (trimmed.contains('.')) {
      return 'Fractional quantities are not allowed';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Enter a valid whole number';
    }
    if (parsed == 0) {
      return 'Quantity must be greater than 0';
    }
    if (parsed < 0) {
      return 'Quantity cannot be negative';
    }
    if (parsed > AppConstants.maxOrderQuantity) {
      return 'Maximum quantity is ${AppFormatters.formatQuantity(AppConstants.maxOrderQuantity)}';
    }

    if (side == OrderSide.buy) {
      final requiredValue = ltp * Decimal.fromInt(parsed);
      if (requiredValue > availableBalance) {
        return 'Insufficient balance';
      }
    } else {
      if (heldQuantity <= 0) {
        return "You don't hold this stock";
      }
      if (parsed > heldQuantity) {
        return 'Exceeds held quantity (${AppFormatters.formatQuantity(heldQuantity)})';
      }
    }
    return null;
  }

  /// Executes a MARKET order atomically at the exact synchronous LTP.
  ///
  /// Computes next wallet, holdings, and order states first, then persists
  /// with rollback protection on failure so state cannot partially mutate.
  Future<OrderExecutionResult> executeMarketOrder({
    required String symbol,
    required OrderSide side,
    required String rawQuantity,
  }) async {
    if (!StockCatalog.isValidSymbol(symbol)) {
      throw const InvalidOrderException('Unknown stock symbol');
    }

    final executedPrice = _feed.ltpOf(symbol);
    final prevBalance = _walletRepo.balance.value;
    final prevHoldings = List<Holding>.from(_holdingsRepo.holdings);
    final heldQty = _holdingsRepo.heldQuantity(symbol);

    final validationError = validateOrderInput(
      rawQuantity: rawQuantity,
      side: side,
      ltp: executedPrice,
      availableBalance: prevBalance,
      heldQuantity: heldQty,
    );
    if (validationError != null) {
      if (validationError == 'Insufficient balance') {
        throw InsufficientBalanceException(validationError);
      }
      if (side == OrderSide.sell &&
          (heldQty <= 0 || validationError.startsWith('Exceeds'))) {
        throw InsufficientHoldingsException(validationError);
      }
      throw InvalidOrderException(validationError);
    }

    final qty = int.parse(rawQuantity.trim());
    final totalValue = executedPrice * Decimal.fromInt(qty);

    final Decimal nextBalance;
    final List<Holding> nextHoldings;

    if (side == OrderSide.buy) {
      nextBalance = prevBalance - totalValue;
      nextHoldings = _computeBuyHoldings(
        current: prevHoldings,
        symbol: symbol,
        qty: qty,
        executedPrice: executedPrice,
      );
    } else {
      nextBalance = prevBalance + totalValue;
      nextHoldings = _computeSellHoldings(
        current: prevHoldings,
        symbol: symbol,
        qty: qty,
      );
    }

    final now = DateTime.now();
    final order = Order(
      id: 'ORD-${now.microsecondsSinceEpoch}',
      symbol: symbol,
      side: side,
      quantity: qty,
      executedPrice: executedPrice,
      totalValue: totalValue,
      timestamp: now,
      status: OrderStatus.executed,
    );

    // Transactional commit with best-effort rollback on persistence failure.
    try {
      await _walletRepo.saveBalance(nextBalance);
      await _holdingsRepo.saveAll(nextHoldings);
      await _orderRepo.addOrder(order);
    } catch (e) {
      try {
        await _walletRepo.saveBalance(prevBalance);
        await _holdingsRepo.saveAll(prevHoldings);
      } catch (_) {
        // Best-effort rollback already attempted.
      }
      rethrow;
    }

    return OrderExecutionResult(order: order, newBalance: nextBalance);
  }

  List<Holding> _computeBuyHoldings({
    required List<Holding> current,
    required String symbol,
    required int qty,
    required Decimal executedPrice,
  }) {
    var updatedExisting = false;
    final result = current.map((holding) {
      if (holding.symbol != symbol) return holding;
      updatedExisting = true;
      final newQty = holding.quantity + qty;
      final newAvg = MoneyUtils.calculateNewAvgCost(
        oldQty: holding.quantity,
        oldAvg: holding.avgCost,
        buyQty: qty,
        buyPrice: executedPrice,
      );
      return holding.copyWith(quantity: newQty, avgCost: newAvg);
    }).toList();

    if (!updatedExisting) {
      result.add(
        Holding(symbol: symbol, quantity: qty, avgCost: executedPrice),
      );
    }
    return result;
  }

  List<Holding> _computeSellHoldings({
    required List<Holding> current,
    required String symbol,
    required int qty,
  }) {
    final result = <Holding>[];
    for (final holding in current) {
      if (holding.symbol != symbol) {
        result.add(holding);
        continue;
      }
      final remaining = holding.quantity - qty;
      if (remaining > 0) {
        // Average cost remains unchanged on partial sell.
        result.add(holding.copyWith(quantity: remaining));
      }
      // If remaining == 0, holding is removed.
    }
    return result;
  }
}
