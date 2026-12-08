import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/money_utils.dart';
import '../services/storage_service.dart';

/// Persists and exposes the user's INR cash balance as an exact [Decimal].
class WalletRepository extends GetxService {
  WalletRepository({StorageService? storage})
      : _storage = storage ?? Get.find<StorageService>();

  final StorageService _storage;

  final Rx<Decimal> balance = AppConstants.startingBalance.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  void load() {
    try {
      final raw = _storage.readRaw(AppConstants.keyWalletBalance);
      if (raw == null) {
        balance.value = AppConstants.startingBalance;
        return;
      }
      final parsed = MoneyUtils.parseDecimal(
        raw,
        fallback: AppConstants.startingBalance,
      );
      if (parsed < Decimal.zero) {
        balance.value = AppConstants.startingBalance;
        return;
      }
      balance.value = parsed;
    } catch (e, st) {
      debugPrint('WalletRepository.load error: $e\n$st');
      balance.value = AppConstants.startingBalance;
    }
  }

  /// Persists [nextBalance] to disk before updating reactive state.
  Future<void> saveBalance(Decimal nextBalance) async {
    if (nextBalance < Decimal.zero) {
      throw ArgumentError.value(
        nextBalance,
        'nextBalance',
        'Wallet balance cannot be negative',
      );
    }
    await _storage.writeRaw(
      AppConstants.keyWalletBalance,
      nextBalance.toString(),
    );
    balance.value = nextBalance;
  }

  Future<void> reset() async {
    await saveBalance(AppConstants.startingBalance);
  }
}
