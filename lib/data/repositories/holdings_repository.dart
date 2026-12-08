import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/stock_catalog.dart';
import '../../models/holding.dart';
import '../services/storage_service.dart';

/// Persists and manages equity holdings reactively.
class HoldingsRepository extends GetxService {
  HoldingsRepository({StorageService? storage})
      : _storage = storage ?? Get.find<StorageService>();

  final StorageService _storage;

  final RxList<Holding> holdings = <Holding>[].obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  void load() {
    try {
      final raw = _storage.readRaw(AppConstants.keyHoldings);
      if (raw == null) {
        holdings.clear();
        return;
      }

      final dynamic decoded = raw is String ? jsonDecode(raw) : raw;
      if (decoded is! List) {
        holdings.clear();
        return;
      }

      final loaded = <String, Holding>{};
      for (final item in decoded) {
        final holding = Holding.tryFromJson(item);
        if (holding == null) continue;
        if (!StockCatalog.isValidSymbol(holding.symbol)) continue;
        loaded[holding.symbol] = holding;
      }
      holdings.assignAll(loaded.values.toList());
    } catch (e, st) {
      debugPrint('HoldingsRepository.load error: $e\n$st');
      holdings.clear();
    }
  }

  Holding? holdingFor(String symbol) {
    for (final h in holdings) {
      if (h.symbol == symbol) return h;
    }
    return null;
  }

  int heldQuantity(String symbol) => holdingFor(symbol)?.quantity ?? 0;

  /// Persists the complete holdings snapshot before updating reactive state.
  Future<void> saveAll(List<Holding> nextHoldings) async {
    final payload = jsonEncode(nextHoldings.map((h) => h.toJson()).toList());
    await _storage.writeRaw(AppConstants.keyHoldings, payload);
    holdings.assignAll(nextHoldings);
  }

  Future<void> reset() async {
    await saveAll(const []);
  }
}
