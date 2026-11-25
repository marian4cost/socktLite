import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';
import 'core/storage/database_helper.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Android usa o sqflite nativo. Linux usa o mesmo banco por meio do FFI.
  if (Platform.isLinux) {
    sqfliteFfiInit();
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
