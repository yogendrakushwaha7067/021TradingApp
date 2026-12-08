import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/errors/app_exceptions.dart';
import '../../data/repositories/watchlist_repository.dart';
import '../../models/watchlist.dart';

class WatchlistController extends GetxController {
  WatchlistController({WatchlistRepository? repository})
      : _repository = repository ?? Get.find<WatchlistRepository>();

  final WatchlistRepository _repository;

  RxList<Watchlist> get watchlists => _repository.watchlists;
  RxnString get activeWatchlistId => _repository.activeWatchlistId;
  Watchlist? get activeWatchlist => _repository.activeWatchlist;

  String? validateName(String name, {String? excludeId}) =>
      _repository.validateName(name, excludeId: excludeId);

  Future<void> selectWatchlist(String id) async {
    try {
      await _repository.setActiveWatchlist(id);
    } catch (e) {
      _showError('Could not switch watchlist.');
    }
  }

  Future<String?> createWatchlist(String name) async {
    try {
      await _repository.createWatchlist(name);
      return null;
    } on WatchlistValidationException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to save watchlist';
    }
  }

  Future<String?> renameWatchlist(String id, String name) async {
    try {
      await _repository.renameWatchlist(id, name);
      return null;
    } on WatchlistValidationException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to rename watchlist';
    }
  }

  Future<void> deleteWatchlist(String id) async {
    try {
      await _repository.deleteWatchlist(id);
    } catch (_) {
      _showError('Failed to delete watchlist.');
    }
  }

  Future<void> addStocks(String watchlistId, List<String> symbols) async {
    try {
      await _repository.addStocks(watchlistId, symbols);
    } catch (_) {
      _showError('Failed to add stocks.');
    }
  }

  Future<void> removeStock(
    String watchlistId,
    String symbol,
    int previousIndex,
  ) async {
    try {
      await _repository.removeStock(watchlistId, symbol);
      Get.closeAllSnackbars();
      Get.snackbar(
        'Removed $symbol',
        'Removed from watchlist',
        snackPosition: SnackPosition.BOTTOM,
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 3),
        mainButton: TextButton(
          onPressed: () {
            Get.closeCurrentSnackbar();
            _repository.insertStockAt(watchlistId, symbol, previousIndex);
          },
          child: const Text('UNDO'),
        ),
      );
    } catch (_) {
      _showError('Failed to remove $symbol.');
    }
  }

  Future<void> reorderStock(
    String watchlistId,
    int oldIndex,
    int newIndex,
  ) async {
    try {
      await _repository.reorderStock(watchlistId, oldIndex, newIndex);
    } catch (_) {
      _showError('Failed to save new order.');
    }
  }

  void openOrderTicket(String symbol) {
    Get.toNamed(
      AppRoutes.orderTicket,
      arguments: {'symbol': symbol},
    );
  }

  void _showError(String message) {
    Get.snackbar(
      'Watchlist Error',
      message,
      snackPosition: SnackPosition.BOTTOM,
      margin: const EdgeInsets.all(12),
    );
  }
}
