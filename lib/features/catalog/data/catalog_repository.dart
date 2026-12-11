// Tento buscar na DummyJSON. Se recebo a lista completa, atualizo a cópia
// salva. Se faltar internet, procuro nessa cópia e aviso à tela quando a uso.

// No roteiro — Carregue a lista completa com internet. Depois, ao tocar em
// Atualizar sem rede, o repositório usa a cópia e avisa a tela.

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/dio_error_handler.dart';
import '../../../core/storage/database_helper.dart';
import '../domain/catalog_category.dart';
import '../domain/remote_product.dart';
import 'catalog_remote_datasource.dart';

/// Injeta o cliente remoto e o banco local no repositório observado pelas telas.
final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(
    CatalogRemoteDataSource(ref.watch(apiClientProvider).dio),
    ref.watch(databaseHelperProvider),
  );
});

class CatalogResult<T> {
  /// Reúne os dados e sua origem para a tela decidir se deve mostrar o aviso offline.
  const CatalogResult(this.data, {this.fromCache = false});

  final T data;
  final bool fromCache;
}

class CatalogRepository {
  /// Recebe as dependências de rede e armazenamento sem criá-las dentro do repositório.
  CatalogRepository(this._remote, this._database);

  final CatalogRemoteDataSource _remote;
  final DatabaseHelper _database;

  Future<List<RemoteProduct>> _merge(
    List<RemoteProduct> products,
    String search,
    String? category,
  ) async {
    final changes = await _readCatalogChangesForConsultation();
    final result = {for (final p in products) p.id: p};
    for (final entry in changes.entries) {
      result.remove(entry.key);
      final json = entry.value;
      if (json != null) {
        final p = RemoteProduct.fromJson(json);
        if ((category == null || p.category == category) &&
            [
              p.title,
              p.description,
              p.category,
              p.brand ?? '',
            ].any((s) => s.toLowerCase().contains(search.toLowerCase()))) {
          result[p.id] = p;
        }
      }
    }
    return result.values.toList();
  }

  Future<void> save(RemoteProduct? original, Map<String, dynamic> data) async {
    if (original == null) {
      final response = await _remote.create(data);
      await _database.createCatalogChange(response.toJson());
    } else if (original.id < 0) {
      await _database.saveCatalogChange(original.id, {
        ...original.toJson(),
        ...data,
        'id': original.id,
      });
    } else {
      final response = await _remote.update(original.id, data);
      await _database.saveCatalogChange(original.id, {
        ...response.toJson(),
        ...original.toJson(),
        ...data,
        'id': original.id,
      });
    }
  }

  Future<void> delete(RemoteProduct product) async {
    if (product.id >= 0) await _remote.delete(product.id);
    await _database.saveCatalogChange(product.id, null);
  }

  /// Prioriza a API e filtra o cache local quando a conexão falha.
  Future<CatalogResult<List<RemoteProduct>>> list({
    required String search,
    required String? category,
    CancelToken? cancelToken,
  }) async {
    try {
      final products = await _remote.list(
        search: search,
        category: category,
        cancelToken: cancelToken,
      );

      // Só a consulta completa substitui o cache. Uma busca contém apenas
      // parte do catálogo e não deve apagar os demais produtos salvos.
      if (search.isEmpty && category == null) {
        try {
          await _database.saveCatalogCache(
            products.map((product) => product.toJson()).toList(),
          );
        } on DatabaseException {
          debugPrint('Não foi possível atualizar o cache do catálogo.');
        }
      }
      return CatalogResult(await _merge(products, search, category));
    } on DioException catch (error) {
      // Somente falhas de conexão ativam a pesquisa offline; sem cache, o erro permanece.
      if (!isConnectionFailure(error)) rethrow;
      final cached = await _readCachedProducts();
      if (cached == null) rethrow;

      final term = search.toLowerCase();
      final filtered = cached.where((product) {
        final matchesCategory =
            category == null || product.category == category;
        // A busca offline procura o termo em vários campos sem distinguir maiúsculas.
        final matchesSearch = [
          product.title,
          product.description,
          product.category,
          product.brand ?? '',
        ].any((field) => field.toLowerCase().contains(term));
        return matchesCategory && matchesSearch;
      });
      return CatalogResult(
        await _merge(filtered.toList(), search, category),
        fromCache: true,
      );
    }
  }

  /// Obtém categorias remotas ou as reconstrói a partir dos produtos em cache.
  Future<CatalogResult<List<CatalogCategory>>> categories({
    CancelToken? cancelToken,
  }) async {
    try {
      return CatalogResult(await _remote.categories(cancelToken: cancelToken));
    } on DioException catch (error) {
      if (!isConnectionFailure(error)) rethrow;
      final cached = await _readCachedProducts();
      if (cached == null) rethrow;

      // Remove categorias repetidas antes de ordenar e preparar os rótulos do filtro.
      final slugs = cached.map((product) => product.category).toSet().toList()
        ..sort();
      return CatalogResult(
        slugs.map((slug) {
          final label = slug.replaceAll('-', ' ');
          return CatalogCategory(
            slug: slug,
            name: label.isEmpty
                ? slug
                : '${label[0].toUpperCase()}${label.substring(1)}',
          );
        }).toList(),
        fromCache: true,
      );
    }
  }

  /// Consulta a ficha do produto e reutiliza a prévia recebida quando falta conexão.
  Future<CatalogResult<RemoteProduct>> details(
    RemoteProduct preview, {
    CancelToken? cancelToken,
  }) async {
    final changes = await _readCatalogChangesForConsultation();
    final cachedChange = changes[preview.id];
    if (cachedChange != null) {
      return CatalogResult(RemoteProduct.fromJson(cachedChange));
    }
    try {
      return CatalogResult(
        await _remote.details(preview.id, cancelToken: cancelToken),
      );
    } on DioException catch (error) {
      if (!isConnectionFailure(error)) rethrow;

      // O card já contém os campos exibidos na ficha de detalhes.
      return CatalogResult(preview, fromCache: true);
    }
  }

  Future<Map<int, Map<String, dynamic>?>>
  _readCatalogChangesForConsultation() async {
    try {
      return await _database.catalogChanges();
    } on DatabaseException {
      // A consulta ainda pode usar a resposta da API ou o cache existente.
      debugPrint('Não foi possível ler as alterações locais do catálogo.');
      return const {};
    }
  }

  /// Converte o cache JSON em produtos; null indica que não existe catálogo salvo.
  Future<List<RemoteProduct>?> _readCachedProducts() async {
    final cache = await _database.getCatalogCache();
    return cache?.map(RemoteProduct.fromJson).toList();
  }
}
