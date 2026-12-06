import 'package:sqflite/sqflite.dart';

import '../../../core/storage/database_helper.dart';
import '../domain/favorite_product.dart';

class FavoritesLocalDataSource {
  FavoritesLocalDataSource(this.helper);
  final DatabaseHelper helper;
  Future<List<FavoriteProduct>> list() async =>
      (await (await helper.database).query(
        'favorites',
        orderBy: 'title',
      )).map(FavoriteProduct.fromMap).toList();
  Future<void> toggle(FavoriteProduct product) async {
    final db = await helper.database;
    await db.transaction((txn) async {
      final removed = await txn.delete(
        'favorites',
        where: 'product_id = ?',
        whereArgs: [product.productId],
      );
      if (removed == 0) {
        await txn.insert(
          'favorites',
          product.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
