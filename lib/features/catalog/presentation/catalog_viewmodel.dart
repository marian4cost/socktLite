import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/catalog_repository.dart';
import '../domain/catalog_category.dart';
import '../domain/remote_product.dart';

typedef CatalogQuery = ({String search, String? category});

final catalogViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<CatalogViewModel, CatalogResult<List<RemoteProduct>>, CatalogQuery>(
      CatalogViewModel.new,
      retry: (count, error) => null,
    );

class CatalogViewModel
    extends AsyncNotifier<CatalogResult<List<RemoteProduct>>> {
  CatalogViewModel(this.query);

  final CatalogQuery query;

  @override
  Future<CatalogResult<List<RemoteProduct>>> build() {
    // Cada busca tem seu próprio provider. Ao trocar o texto, a busca
    // anterior perde o observador e seu pedido HTTP pode ser cancelado.
    final cancelToken = CancelToken();
    ref.onDispose(cancelToken.cancel);
    return ref
        .watch(catalogRepositoryProvider)
        .list(
          search: query.search,
          category: query.category,
          cancelToken: cancelToken,
        );
  }
}

final catalogCategoriesProvider =
    FutureProvider.autoDispose<CatalogResult<List<CatalogCategory>>>((ref) {
      final cancelToken = CancelToken();
      ref.onDispose(cancelToken.cancel);
      return ref
          .watch(catalogRepositoryProvider)
          .categories(cancelToken: cancelToken);
    }, retry: (count, error) => null);

final catalogDetailsProvider = FutureProvider.autoDispose
    .family<CatalogResult<RemoteProduct>, RemoteProduct>((ref, preview) {
      final cancelToken = CancelToken();
      ref.onDispose(cancelToken.cancel);
      return ref
          .watch(catalogRepositoryProvider)
          .details(preview, cancelToken: cancelToken);
    }, retry: (count, error) => null);
