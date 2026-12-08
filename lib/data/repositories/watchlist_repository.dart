import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/stock_catalog.dart';
import '../../core/errors/app_exceptions.dart';
import '../../models/watchlist.dart';
import '../services/storage_service.dart';

/// Persists multiple named watchlists and their ordered symbol lists.
class WatchlistRepository extends GetxService {
  WatchlistRepository({StorageService? storage})
      : _storage = storage ?? Get.find<StorageService>();

  final StorageService _storage;

  final RxList<Watchlist> watchlists = <Watchlist>[].obs;
  final RxnString activeWatchlistId = RxnString();

  static const List<String> _defaultSeedSymbols = [
    'RELIANCE',
    'TCS',
    'INFY',
    'HDFCBANK',
  ];

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Watchlist? get activeWatchlist {
    final id = activeWatchlistId.value;
    if (id == null) return null;
    for (final wl in watchlists) {
      if (wl.id == id) return wl;
    }
    return watchlists.isNotEmpty ? watchlists.first : null;
  }

  void load() {
    try {
      final hasSeeded =
          _storage.readRaw(AppConstants.keySeededWatchlist) == true;
      final raw = _storage.readRaw(AppConstants.keyWatchlists);

      if (raw == null && !hasSeeded) {
        _seedDefaultSync();
        return;
      }

      if (raw == null) {
        watchlists.clear();
        activeWatchlistId.value = null;
        return;
      }

      final dynamic decoded = raw is String ? jsonDecode(raw) : raw;
      if (decoded is! List) {
        if (!hasSeeded) {
          _seedDefaultSync();
        } else {
          watchlists.clear();
          activeWatchlistId.value = null;
        }
        return;
      }

      final loaded = <Watchlist>[];
      final seenIds = <String>{};
      for (final item in decoded) {
        final wl = Watchlist.tryFromJson(item);
        if (wl == null || !seenIds.add(wl.id)) continue;
        // Filter out unknown symbols defensively.
        final validSymbols = wl.symbols
            .where((s) => StockCatalog.isValidSymbol(s))
            .toList();
        loaded.add(wl.copyWith(symbols: validSymbols));
      }

      watchlists.assignAll(loaded);

      final savedActiveId =
          _storage.readRaw(AppConstants.keyActiveWatchlistId)?.toString();
      if (savedActiveId != null &&
          watchlists.any((w) => w.id == savedActiveId)) {
        activeWatchlistId.value = savedActiveId;
      } else {
        activeWatchlistId.value =
            watchlists.isNotEmpty ? watchlists.first.id : null;
      }
    } catch (e, st) {
      debugPrint('WatchlistRepository.load error: $e\n$st');
      _seedDefaultSync();
    }
  }

  void _seedDefaultSync() {
    final seeded = Watchlist(
      id: _generateId(),
      name: AppConstants.defaultWatchlistName,
      symbols: List<String>.from(_defaultSeedSymbols),
    );
    watchlists.assignAll([seeded]);
    activeWatchlistId.value = seeded.id;
    // Persist asynchronously; UI already has seeded data immediately.
    _persistAll();
    _storage.writeRaw(AppConstants.keySeededWatchlist, true);
  }

  String? validateName(String rawName, {String? excludeId}) {
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return 'Watchlist name cannot be empty';
    }
    if (trimmed.length > AppConstants.maxWatchlistNameLength) {
      return 'Max ${AppConstants.maxWatchlistNameLength} characters allowed';
    }
    final lower = trimmed.toLowerCase();
    for (final wl in watchlists) {
      if (excludeId != null && wl.id == excludeId) continue;
      if (wl.name.toLowerCase() == lower) {
        return 'A watchlist named "${wl.name}" already exists';
      }
    }
    return null;
  }

  Future<Watchlist> createWatchlist(String rawName) async {
    final error = validateName(rawName);
    if (error != null) throw WatchlistValidationException(error);

    final created = Watchlist(
      id: _generateId(),
      name: rawName.trim(),
      symbols: const [],
    );
    final next = [...watchlists, created];
    await _persistWatchlists(next, nextActiveId: created.id);
    await _storage.writeRaw(AppConstants.keySeededWatchlist, true);
    return created;
  }

  Future<void> renameWatchlist(String id, String rawName) async {
    final error = validateName(rawName, excludeId: id);
    if (error != null) throw WatchlistValidationException(error);

    final next = watchlists
        .map((w) => w.id == id ? w.copyWith(name: rawName.trim()) : w)
        .toList();
    await _persistWatchlists(next);
  }

  Future<void> deleteWatchlist(String id) async {
    final next = watchlists.where((w) => w.id != id).toList();
    String? nextActive = activeWatchlistId.value;
    if (nextActive == id || !next.any((w) => w.id == nextActive)) {
      nextActive = next.isNotEmpty ? next.first.id : null;
    }
    await _persistWatchlists(next, nextActiveId: nextActive, forceActive: true);
    await _storage.writeRaw(AppConstants.keySeededWatchlist, true);
  }

  Future<void> setActiveWatchlist(String id) async {
    if (!watchlists.any((w) => w.id == id)) return;
    activeWatchlistId.value = id;
    await _storage.writeRaw(AppConstants.keyActiveWatchlistId, id);
  }

  Future<void> addStocks(String watchlistId, List<String> symbolsToAdd) async {
    final validIncoming = symbolsToAdd
        .where((s) => StockCatalog.isValidSymbol(s))
        .toList();
    if (validIncoming.isEmpty) return;

    final next = watchlists.map((wl) {
      if (wl.id != watchlistId) return wl;
      final existing = Set<String>.from(wl.symbols);
      final updated = List<String>.from(wl.symbols);
      for (final s in validIncoming) {
        if (existing.add(s)) {
          updated.add(s);
        }
      }
      return wl.copyWith(symbols: updated);
    }).toList();

    await _persistWatchlists(next);
  }

  Future<void> removeStock(String watchlistId, String symbol) async {
    final next = watchlists.map((wl) {
      if (wl.id != watchlistId) return wl;
      return wl.copyWith(
        symbols: wl.symbols.where((s) => s != symbol).toList(),
      );
    }).toList();
    await _persistWatchlists(next);
  }

  Future<void> insertStockAt(
    String watchlistId,
    String symbol,
    int index,
  ) async {
    if (!StockCatalog.isValidSymbol(symbol)) return;
    final next = watchlists.map((wl) {
      if (wl.id != watchlistId) return wl;
      if (wl.symbols.contains(symbol)) return wl;
      final updated = List<String>.from(wl.symbols);
      final clampedIndex = index.clamp(0, updated.length);
      updated.insert(clampedIndex, symbol);
      return wl.copyWith(symbols: updated);
    }).toList();
    await _persistWatchlists(next);
  }

  Future<void> reorderStock(
    String watchlistId,
    int oldIndex,
    int newIndex,
  ) async {
    final next = watchlists.map((wl) {
      if (wl.id != watchlistId) return wl;
      final updated = List<String>.from(wl.symbols);
      if (oldIndex < 0 || oldIndex >= updated.length) return wl;
      var targetIndex = newIndex;
      if (oldIndex < targetIndex) {
        targetIndex -= 1;
      }
      if (targetIndex < 0 || targetIndex >= updated.length) return wl;
      final item = updated.removeAt(oldIndex);
      updated.insert(targetIndex, item);
      return wl.copyWith(symbols: updated);
    }).toList();

    await _persistWatchlists(next);
  }

  Future<void> reset() async {
    final seeded = Watchlist(
      id: _generateId(),
      name: AppConstants.defaultWatchlistName,
      symbols: List<String>.from(_defaultSeedSymbols),
    );
    await _persistWatchlists(
      [seeded],
      nextActiveId: seeded.id,
      forceActive: true,
    );
    await _storage.writeRaw(AppConstants.keySeededWatchlist, true);
  }

  Future<void> _persistWatchlists(
    List<Watchlist> next, {
    String? nextActiveId,
    bool forceActive = false,
  }) async {
    final payload = jsonEncode(next.map((w) => w.toJson()).toList());
    await _storage.writeRaw(AppConstants.keyWatchlists, payload);

    if (forceActive || nextActiveId != null) {
      if (nextActiveId == null) {
        await _storage.remove(AppConstants.keyActiveWatchlistId);
      } else {
        await _storage.writeRaw(AppConstants.keyActiveWatchlistId, nextActiveId);
      }
      activeWatchlistId.value = nextActiveId;
    }
    watchlists.assignAll(next);
  }

  Future<void> _persistAll() async {
    try {
      final payload = jsonEncode(watchlists.map((w) => w.toJson()).toList());
      await _storage.writeRaw(AppConstants.keyWatchlists, payload);
      final id = activeWatchlistId.value;
      if (id != null) {
        await _storage.writeRaw(AppConstants.keyActiveWatchlistId, id);
      }
    } catch (e, st) {
      debugPrint('WatchlistRepository._persistAll error: $e\n$st');
    }
  }

  String _generateId() =>
      'wl_${DateTime.now().microsecondsSinceEpoch}_${watchlists.length}';
}
