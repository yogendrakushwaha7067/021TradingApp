import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../core/constants/app_constants.dart';

/// Minimal key-value abstraction so repositories can be tested in-memory.
abstract class KeyValueStore {
  T? read<T>(String key);
  Future<void> write(String key, dynamic value);
  Future<void> remove(String key);
}

class GetStorageKeyValueStore implements KeyValueStore {
  GetStorageKeyValueStore(this._box);

  final GetStorage _box;

  @override
  T? read<T>(String key) => _box.read<T>(key);

  @override
  Future<void> write(String key, dynamic value) => _box.write(key, value);

  @override
  Future<void> remove(String key) => _box.remove(key);
}

class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, dynamic> _data = <String, dynamic>{};

  @override
  T? read<T>(String key) {
    final val = _data[key];
    return val is T ? val : null;
  }

  @override
  Future<void> write(String key, dynamic value) async {
    _data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }
}

/// Safe wrapper over [GetStorage] with defensive error handling.
class StorageService extends GetxService {
  StorageService({KeyValueStore? store}) : _overrideStore = store;

  final KeyValueStore? _overrideStore;
  late KeyValueStore _store;
  bool _initialized = false;

  Future<StorageService> init() async {
    if (_initialized) return this;
    if (_overrideStore != null) {
      _store = _overrideStore;
      _initialized = true;
      return this;
    }

    await GetStorage.init(AppConstants.storageContainer);
    _store = GetStorageKeyValueStore(
      GetStorage(AppConstants.storageContainer),
    );
    _initialized = true;
    return this;
  }

  dynamic readRaw(String key) {
    try {
      return _store.read<dynamic>(key);
    } catch (e, st) {
      debugPrint('StorageService.readRaw($key) error: $e\n$st');
      return null;
    }
  }

  Future<void> writeRaw(String key, dynamic value) async {
    try {
      await _store.write(key, value);
    } catch (e, st) {
      debugPrint('StorageService.writeRaw($key) error: $e\n$st');
      rethrow;
    }
  }

  Future<void> remove(String key) async {
    try {
      await _store.remove(key);
    } catch (e, st) {
      debugPrint('StorageService.remove($key) error: $e\n$st');
      rethrow;
    }
  }
}
