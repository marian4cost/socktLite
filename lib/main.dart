// O StockLite começa aqui. Preparo o Flutter e escolho como o app vai usar o
// SQLite em cada plataforma. O ProviderScope dá às telas acesso ao Riverpod.

// No roteiro — Comece aqui. Antes de digitar phone, o app prepara o banco e
// coloca as telas dentro do ProviderScope.

import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'app.dart';
import 'core/storage/database_helper.dart';

// O Riverpod entrega a fábrica SQLite apropriada à plataforma.
Future<void> main() async {
  // Prepara a comunicação com os plugins antes de chamar qualquer serviço nativo.
  WidgetsFlutterBinding.ensureInitialized();
  // Android usa o sqflite nativo. Linux usa o mesmo banco por meio do FFI.
  if (Platform.isLinux) {
    sqfliteFfiInit();
    // Guarda o banco em uma pasta persistente do aplicativo, fora da pasta de build.
    final directory = await getApplicationSupportDirectory();
    await databaseFactoryFfi.setDatabasesPath(directory.path);
    runApp(
      ProviderScope(
        // Esta substituição vale para todos os providers dentro da árvore no Linux.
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
