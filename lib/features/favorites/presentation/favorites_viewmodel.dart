import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../catalog/domain/remote_product.dart';
import '../domain/favorite_product.dart';
import '../data/favorites_repository.dart';

final favoritesViewModelProvider =
    AsyncNotifierProvider<FavoritesViewModel, List<FavoriteProduct>>(
      FavoritesViewModel.new,
    );

class FavoritesViewModel extends AsyncNotifier<List<FavoriteProduct>> {
  @override
  Future<List<FavoriteProduct>> build() =>
      ref.watch(favoritesRepositoryProvider).list();
  Future<void> toggleFavorite(RemoteProduct product) async {
    await ref.read(favoritesRepositoryProvider).toggle(product);
    ref.invalidateSelf();
  }
}
