// Recebo o termo ou a categoria e peço os produtos ao repositório. A tela
// acompanha a busca e mostra a espera, o resultado ou um erro.

// No roteiro — Depois de digitar phone, este arquivo leva o termo ao
// repositório. A tela mostra o carregamento até receber produtos ou um erro.

// função de filtragem de produtos

import 'package:dio/dio.dart';

import '../../favorites/presentation/favorites_viewmodel.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/catalog_repository.dart';
import '../domain/catalog_category.dart';
import '../domain/remote_product.dart';

final catalogMutationProvider = Provider((ref) => CatalogMutation(ref));

class CatalogMutation {
  CatalogMutation(this.ref);
  final Ref ref;
  Future<void> save(RemoteProduct? product, Map<String, dynamic> data) async {
    await ref.read(catalogRepositoryProvider).save(product, data);
    refresh();
  }

  Future<void> delete(RemoteProduct product) async {
    await ref.read(catalogRepositoryProvider).delete(product);
    refresh();
  }

  void refresh() {
    ref.invalidate(favoritesViewModelProvider);
    ref.invalidate(catalogViewModelProvider);
    ref.invalidate(catalogDetailsProvider);
    ref.invalidate(catalogCategoriesProvider);
  }
}

// O par de filtros forma a chave que identifica uma consulta do Riverpod.
typedef CatalogQuery = ({String search, String? category});

/// Mantém um estado assíncrono independente por busca e categoria, descartado sem observadores.
final catalogViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<CatalogViewModel, CatalogResult<List<RemoteProduct>>, CatalogQuery>(
      // O Riverpod cria um ViewModel para cada combinação de busca e categoria.
      CatalogViewModel.new,
      // A interface mostra o erro e oferece uma tentativa manual.
      retry: (count, error) => null,
    );

class CatalogViewModel
    extends AsyncNotifier<CatalogResult<List<RemoteProduct>>> {
  /// Associa esta instância à combinação de filtros que identifica sua consulta.
  CatalogViewModel(this.query);

  final CatalogQuery query;

  @override
  /// Carrega os produtos pelo repositório e cancela a requisição ao descartar o provider.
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

/// Carrega categorias sob demanda e cancela a chamada quando o provider é descartado.
final catalogCategoriesProvider =
    FutureProvider.autoDispose<CatalogResult<List<CatalogCategory>>>((ref) {
      final cancelToken = CancelToken();
      ref.onDispose(cancelToken.cancel);
      return ref
          .watch(catalogRepositoryProvider)
          .categories(cancelToken: cancelToken);
    }, retry: (count, error) => null);

/// Cria uma consulta de detalhes por prévia de produto, com cancelamento no descarte.
final catalogDetailsProvider = FutureProvider.autoDispose
    .family<CatalogResult<RemoteProduct>, RemoteProduct>((ref, preview) {
      final cancelToken = CancelToken();
      ref.onDispose(cancelToken.cancel);
      return ref
          .watch(catalogRepositoryProvider)
          .details(preview, cancelToken: cancelToken);
    }, retry: (count, error) => null);
