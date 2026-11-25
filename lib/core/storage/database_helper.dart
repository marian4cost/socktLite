import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

final databaseFactoryProvider = Provider<DatabaseFactory>(
  (ref) => databaseFactory,
);

final databaseHelperProvider = Provider<DatabaseHelper>(
  (ref) => DatabaseHelper(ref.watch(databaseFactoryProvider)),
);

class DatabaseHelper {
  DatabaseHelper(this._factory, {String? databasePath}) : _path = databasePath;

  final DatabaseFactory _factory;
  final String? _path;
  Database? _database;

  Future<Database> get database async {
    final current = _database;
    if (current != null) return current;

    final filename =
        _path ?? path.join(await _factory.getDatabasesPath(), 'stocklite.db');

    // O sqflite reutiliza a conexão quando duas telas abrem o mesmo caminho.
    return _database = await _factory.openDatabase(
      filename,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (database, version) async {
          await database.execute('''
            CREATE TABLE local_products (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT NOT NULL,
              description TEXT,
              category TEXT NOT NULL,
              price REAL NOT NULL CHECK (price > 0),
              quantity INTEGER NOT NULL CHECK (quantity >= 0),
              imageUrl TEXT
            )
          ''');
          await database.execute('''
            CREATE TABLE favorites (
              product_id INTEGER PRIMARY KEY,
              title TEXT NOT NULL,
              price REAL NOT NULL,
              thumbnail TEXT NOT NULL,
              category TEXT NOT NULL
            )
          ''');
          await database.execute('''
            CREATE TABLE products_cache (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              products_json TEXT NOT NULL
            )
          ''');
        },
      ),
    );
  }

  /// Substitui a lista inteira em uma única operação de banco.
  Future<void> saveCatalogCache(List<Map<String, dynamic>> products) async {
    final db = await database;
    await db.insert('products_cache', {
      'id': 1,
      'products_json': jsonEncode(products),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// null indica que ainda não houve uma consulta completa bem-sucedida.
  Future<List<Map<String, dynamic>>?> getCatalogCache() async {
    final db = await database;
    final rows = await db.query('products_cache', where: 'id = 1');
    if (rows.isEmpty) return null;

    final data = jsonDecode(rows.single['products_json'] as String) as List;
    return data.cast<Map<String, dynamic>>();
  }
}
