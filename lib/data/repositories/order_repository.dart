import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/stock_catalog.dart';
import '../../models/order.dart';
import '../services/storage_service.dart';

/// Persists executed order history (newest first).
class OrderRepository extends GetxService {
  OrderRepository({StorageService? storage})
      : _storage = storage ?? Get.find<StorageService>();

  final StorageService _storage;

  final RxList<Order> orders = <Order>[].obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  void load() {
    try {
      final raw = _storage.readRaw(AppConstants.keyOrders);
      if (raw == null) {
        orders.clear();
        return;
      }

      final dynamic decoded = raw is String ? jsonDecode(raw) : raw;
      if (decoded is! List) {
        orders.clear();
        return;
      }

      final parsed = <Order>[];
      for (final item in decoded) {
        final order = Order.tryFromJson(item);
        if (order == null) continue;
        if (!StockCatalog.isValidSymbol(order.symbol)) continue;
        parsed.add(order);
      }
      parsed.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      orders.assignAll(parsed);
    } catch (e, st) {
      debugPrint('OrderRepository.load error: $e\n$st');
      orders.clear();
    }
  }

  Future<void> addOrder(Order order) async {
    final next = <Order>[order, ...orders];
    final payload = jsonEncode(next.map((o) => o.toJson()).toList());
    await _storage.writeRaw(AppConstants.keyOrders, payload);
    orders.assignAll(next);
  }

  Future<void> reset() async {
    await _storage.writeRaw(AppConstants.keyOrders, jsonEncode(const []));
    orders.clear();
  }
}
