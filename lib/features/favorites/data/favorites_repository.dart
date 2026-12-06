import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/database_helper.dart';
import '../../catalog/domain/remote_product.dart';
import '../domain/favorite_product.dart';
import 'favorites_local_datasource.dart';

final favoritesRepositoryProvider = Provider(
  (ref) => FavoritesRepository(
    FavoritesLocalDataSource(ref.watch(databaseHelperProvider)),
  ),
);

class FavoritesRepository {
  FavoritesRepository(this.local);
  final FavoritesLocalDataSource local;
  Future<List<FavoriteProduct>> list() => local.list();
  Future<void> toggle(RemoteProduct product) =>
      local.toggle(FavoriteProduct.fromProduct(product));
}
