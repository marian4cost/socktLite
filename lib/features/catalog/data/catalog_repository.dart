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

final catalogRepositoryProvider = Provider<CatalogRepository>((ref) {
  return CatalogRepository(
    CatalogRemoteDataSource(ref.watch(apiClientProvider).dio),
    ref.watch(databaseHelperProvider),
  );
});

class CatalogResult<T> {
  const CatalogResult(this.data, {this.fromCache = false});

  final T data;
  final bool fromCache;
}

class CatalogRepository {
  CatalogRepository(this._remote, this._database);

  final CatalogRemoteDataSource _remote;
  final DatabaseHelper _database;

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
      return CatalogResult(products);
    } on DioException catch (error) {
      if (!isConnectionFailure(error)) rethrow;
      final cached = await _readCachedProducts();
      if (cached == null) rethrow;

      final term = search.toLowerCase();
      final filtered = cached.where((product) {
        final matchesCategory =
            category == null || product.category == category;
        final matchesSearch = [
          product.title,
          product.description,
          product.category,
          product.brand ?? '',
        ].any((field) => field.toLowerCase().contains(term));
        return matchesCategory && matchesSearch;
      });
      return CatalogResult(filtered.toList(), fromCache: true);
    }
  }

  Future<CatalogResult<List<CatalogCategory>>> categories({
    CancelToken? cancelToken,
  }) async {
    try {
      return CatalogResult(await _remote.categories(cancelToken: cancelToken));
    } on DioException catch (error) {
      if (!isConnectionFailure(error)) rethrow;
      final cached = await _readCachedProducts();
      if (cached == null) rethrow;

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

  Future<CatalogResult<RemoteProduct>> details(
    RemoteProduct preview, {
    CancelToken? cancelToken,
  }) async {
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

  Future<List<RemoteProduct>?> _readCachedProducts() async {
    final cache = await _database.getCatalogCache();
    return cache?.map(RemoteProduct.fromJson).toList();
  }
}
