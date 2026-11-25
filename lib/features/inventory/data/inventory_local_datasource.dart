import '../../../core/storage/database_helper.dart';
import '../domain/local_product.dart';

class InventoryLocalDataSource {
  const InventoryLocalDataSource(this._database);

  static const _table = 'local_products';
  final DatabaseHelper _database;

  Future<List<LocalProduct>> list() async {
    final db = await _database.database;
    final rows = await db.query(_table, orderBy: 'name COLLATE NOCASE, id');
    return rows.map(LocalProduct.fromMap).toList();
  }

  Future<void> save(LocalProduct product) async {
    final db = await _database.database;
    final id = product.id;
    if (id == null) {
      await db.insert(_table, product.toMap());
    } else {
      final changed = await db.update(
        _table,
        product.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      if (changed == 0) {
        throw StateError('O produto não existe mais no estoque.');
      }
    }
  }

  Future<void> delete(int id) async {
    final db = await _database.database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}
