import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:stocklite/core/storage/database_helper.dart';

void main() {
  test('migração v1 para v2 preserva estoque, favoritos e cache', () async {
    sqfliteFfiInit();
    final directory = await Directory.systemTemp.createTemp('stocklite_v1_');
    addTearDown(() => directory.delete(recursive: true));
    final filename = path.join(directory.path, 'stocklite.db');
    final factory = databaseFactoryFfiNoIsolate;
    const product = {
      'id': 8,
      'title': 'Mesa',
      'category': 'furniture',
      'price': 100.0,
    };

    // Reproduz as tabelas presentes no banco entregue na etapa 1.
    final old = await factory.openDatabase(
      filename,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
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
          await db.execute('''
            CREATE TABLE favorites (
              product_id INTEGER PRIMARY KEY,
              title TEXT NOT NULL,
              price REAL NOT NULL,
              thumbnail TEXT NOT NULL,
              category TEXT NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE products_cache (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              products_json TEXT NOT NULL
            )
          ''');
        },
      ),
    );
    await old.insert('local_products', {
      'name': 'Caderno',
      'category': 'Papelaria',
      'price': 12.5,
      'quantity': 3,
    });
    await old.insert('favorites', {
      'product_id': 8,
      'title': 'Mesa',
      'price': 100.0,
      'thumbnail': '',
      'category': 'furniture',
    });
    await old.insert('products_cache', {
      'id': 1,
      'products_json': jsonEncode([product]),
    });
    await old.close();

    final helper = DatabaseHelper(factory, databasePath: filename);
    final migrated = await helper.database;
    addTearDown(migrated.close);
    expect(await migrated.getVersion(), 2);
    expect(
      (await migrated.query('local_products')).single,
      containsPair('quantity', 3),
    );
    expect(
      (await migrated.query('favorites')).single,
      containsPair('product_id', 8),
    );
    expect(await helper.getCatalogCache(), [product]);
    expect(await helper.catalogChanges(), isEmpty);
  });
}
