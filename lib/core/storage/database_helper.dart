// Abro o SQLite e preparo as tabelas. Quando funciona a consulta completa do
// catálogo, guardo uma cópia da lista. Os itens do estoque ficam em uma tabela
// própria.

// No roteiro — A lista completa que carreguei com internet fica disponível
// para o teste offline. O Caderno cadastrado depois vai para outra tabela do
// mesmo banco.

// preparação das minhas tabelas no sqllite

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

// Permite que o Linux injete a fábrica SQLite por FFI.
final databaseFactoryProvider = Provider<DatabaseFactory>(
  (ref) => databaseFactory,
);

// Usa a fábrica SQLite configurada para este escopo.
final databaseHelperProvider = Provider<DatabaseHelper>(
  (ref) => DatabaseHelper(ref.watch(databaseFactoryProvider)),
);

class DatabaseHelper {
  // O caminho opcional permite abrir um arquivo separado nos testes.
  DatabaseHelper(this._factory, {String? databasePath}) : _path = databasePath;

  final DatabaseFactory _factory;
  final String? _path;
  Database? _database;

  // Abre o banco uma vez. A versão 2 acrescentou as alterações do catálogo.
  Future<Database> get database async {
    final current = _database;
    if (current != null) return current;

    // O caminho opcional permite aos testes usar um arquivo próprio ou um banco em memória.
    final filename =
        _path ?? path.join(await _factory.getDatabasesPath(), 'stocklite.db');

    // O sqflite reutiliza a conexão quando duas telas abrem o mesmo caminho.
    return _database = await _factory.openDatabase(
      filename,
      options: OpenDatabaseOptions(
        version: 2,
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
              'CREATE TABLE catalog_changes (id INTEGER PRIMARY KEY, payload TEXT)',
            );
          }
        },
        onCreate: (database, version) async {
          await database.execute(
            'CREATE TABLE catalog_changes (id INTEGER PRIMARY KEY, payload TEXT)',
          );
          // O estoque tem ID próprio e o SQLite também verifica preço e quantidade.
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
          // A etapa 1 prepara a tabela. A ação de favoritar chegou na etapa 3.
          await database.execute('''
            CREATE TABLE favorites (
              product_id INTEGER PRIMARY KEY,
              title TEXT NOT NULL,
              price REAL NOT NULL,
              thumbnail TEXT NOT NULL,
              category TEXT NOT NULL
            )
          ''');
          // A chave fixa permite substituir o catálogo completo em uma única operação.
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

  Future<Map<int, Map<String, dynamic>?>> catalogChanges() async {
    final rows = await (await database).query('catalog_changes');
    return {
      for (final row in rows)
        row['id'] as int: row['payload'] == null
            ? null
            : jsonDecode(row['payload'] as String) as Map<String, dynamic>,
    };
  }

  Future<void> createCatalogChange(Map<String, dynamic> payload) async {
    final db = await database;
    // DummyJSON reutiliza IDs. A transação reserva um ID local por criação,
    // inclusive quando duas respostas de POST chegam simultaneamente.
    await db.transaction((txn) async {
      final rows = await txn.rawQuery(
        'SELECT MIN(id) AS minimum_id FROM catalog_changes WHERE id < 0',
      );
      final id = (rows.single['minimum_id'] as int? ?? 0) - 1;
      await txn.insert('catalog_changes', {
        'id': id,
        'payload': jsonEncode({...payload, 'id': id}),
      });
    });
  }

  Future<void> saveCatalogChange(int id, Map<String, dynamic>? payload) async {
    final db = await database;
    // A alteração e o resumo salvo nos favoritos representam o mesmo produto.
    await db.transaction((txn) async {
      await txn.insert('catalog_changes', {
        'id': id,
        'payload': payload == null ? null : jsonEncode(payload),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      if (payload == null) {
        await txn.delete('favorites', where: 'product_id = ?', whereArgs: [id]);
      } else {
        await txn.update(
          'favorites',
          {
            'title': payload['title'],
            'price': payload['price'],
            'thumbnail': payload['thumbnail'],
            'category': payload['category'],
          },
          where: 'product_id = ?',
          whereArgs: [id],
        );
      }
    });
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
    // O cache conserva uma única listagem completa, identificada pela chave 1.
    final rows = await db.query('products_cache', where: 'id = 1');
    if (rows.isEmpty) return null;

    // Converte o texto gravado em uma lista de mapas que o repositório pode ler.
    final data = jsonDecode(rows.single['products_json'] as String) as List;
    return data.cast<Map<String, dynamic>>();
  }
}
