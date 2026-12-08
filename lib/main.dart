import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app/app.dart';
import 'data/services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Get.putAsync<StorageService>(
    () => StorageService().init(),
    permanent: true,
  );
  runApp(const TradingApp());
}
