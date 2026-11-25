import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';
import 'core/storage/database_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android usa o sqflite nativo. Linux usa o mesmo banco por meio do FFI.
  if (Platform.isLinux) {
    sqfliteFfiInit();
    final directory = await getApplicationSupportDirectory();
    await databaseFactoryFfi.setDatabasesPath(directory.path);
    runApp(
      ProviderScope(
        overrides: [
          databaseFactoryProvider.overrideWithValue(databaseFactoryFfi),
        ],
        child: const StockLiteApp(),
      ),
    );
  } else {
    runApp(const ProviderScope(child: StockLiteApp()));
  }
}
