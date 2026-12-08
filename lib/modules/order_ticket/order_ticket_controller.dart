import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/errors/app_exceptions.dart';
import '../../data/repositories/holdings_repository.dart';
import '../../data/repositories/wallet_repository.dart';
import '../../data/services/market_feed_service.dart';
import '../../data/services/order_execution_service.dart';
import '../../models/enums.dart';

class OrderTicketController extends GetxController {
  OrderTicketController({
    MarketFeedService? feed,
    WalletRepository? walletRepo,
    HoldingsRepository? holdingsRepo,
    OrderExecutionService? executionService,
  })  : _feed = feed ?? Get.find<MarketFeedService>(),
        _walletRepo = walletRepo ?? Get.find<WalletRepository>(),
        _holdingsRepo = holdingsRepo ?? Get.find<HoldingsRepository>(),
        _executionService =
            executionService ?? Get.find<OrderExecutionService>();

  final MarketFeedService _feed;
  final WalletRepository _walletRepo;
  final HoldingsRepository _holdingsRepo;
  final OrderExecutionService _executionService;

  final TextEditingController quantityController = TextEditingController();

  final RxString selectedSymbol = StockCatalog.symbols.first.obs;
  final Rx<OrderSide> side = OrderSide.buy.obs;
  final RxString rawQuantity = ''.obs;
  final RxBool isSubmitting = false.obs;

  MarketFeedService get feed => _feed;
  WalletRepository get walletRepo => _walletRepo;
  HoldingsRepository get holdingsRepo => _holdingsRepo;

  @override
  void onInit() {
    super.onInit();
    _readInitialArguments();
  }

  void _readInitialArguments() {
    final args = Get.arguments;
    String? initialSymbol;
    OrderSide? initialSide;

    if (args is Map) {
      initialSymbol = args['symbol']?.toString();
      final sideArg = args['side'];
      if (sideArg is OrderSide) {
        initialSide = sideArg;
      }
    } else if (args is String) {
      initialSymbol = args;
    }

    if (initialSymbol != null && StockCatalog.isValidSymbol(initialSymbol)) {
      selectedSymbol.value = initialSymbol;
    }
    if (initialSide != null) {
      side.value = initialSide;
    }
  }

  void selectSymbol(String symbol) {
    if (StockCatalog.isValidSymbol(symbol)) {
      selectedSymbol.value = symbol;
    }
  }

  void setSide(OrderSide nextSide) {
    side.value = nextSide;
  }

  void onQuantityChanged(String value) {
    rawQuantity.value = value;
  }

  void setQuickQuantity(int qty) {
    final text = qty.toString();
    quantityController.text = text;
    quantityController.selection = TextSelection.collapsed(offset: text.length);
    rawQuantity.value = text;
  }

  int? get parsedQuantity {
    final trimmed = rawQuantity.value.trim();
    if (trimmed.isEmpty) return null;
    final val = int.tryParse(trimmed);
    if (val == null || val <= 0) return null;
    return val;
  }

  /// Reactive validation error evaluated against live LTP, balance, and holdings.
  String? get validationError {
    final symbol = selectedSymbol.value;
    final ltp = _feed.quoteOf(symbol).value.ltp;
    final balance = _walletRepo.balance.value;
    final heldQty = _holdingsRepo.heldQuantity(symbol);

    return OrderExecutionService.validateOrderInput(
      rawQuantity: rawQuantity.value,
      side: side.value,
      ltp: ltp,
      availableBalance: balance,
      heldQuantity: heldQty,
    );
  }

  Decimal get projectedOrderValue {
    final qty = parsedQuantity;
    if (qty == null) return Decimal.zero;
    final ltp = _feed.quoteOf(selectedSymbol.value).value.ltp;
    return ltp * Decimal.fromInt(qty);
  }

  bool get canSubmit => !isSubmitting.value && validationError == null;

  Future<void> submitOrder() async {
    if (isSubmitting.value) return;
    isSubmitting.value = true;

    try {
      final result = await _executionService.executeMarketOrder(
        symbol: selectedSymbol.value,
        side: side.value,
        rawQuantity: rawQuantity.value,
      );

      Get.offNamed(
        AppRoutes.orderConfirmation,
        arguments: result,
      );
    } on AppException catch (e) {
      Get.snackbar(
        'Order Rejected',
        e.message,
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(12),
      );
    } catch (e) {
      Get.snackbar(
        'Order Failed',
        'Unexpected error placing order. Please try again.',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(12),
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    quantityController.dispose();
    super.onClose();
  }
}
