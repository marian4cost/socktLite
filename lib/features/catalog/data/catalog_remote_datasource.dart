import 'package:dio/dio.dart';

import '../domain/catalog_category.dart';
import '../domain/remote_product.dart';

/// Conhece o formato das respostas da DummyJSON e converte JSON em modelos.
class CatalogRemoteDataSource {
  const CatalogRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<RemoteProduct>> list({
    String search = '',
    String? category,
    CancelToken? cancelToken,
  }) async {
    var endpoint = '/products';
    final parameters = <String, dynamic>{'limit': 0};

    if (search.isNotEmpty) {
      endpoint = '/products/search';
      parameters['q'] = search;
    } else if (category != null) {
      endpoint = '/products/category/${Uri.encodeComponent(category)}';
    }

    final response = await _dio.get<Map<String, dynamic>>(
      endpoint,
      queryParameters: parameters,
      cancelToken: cancelToken,
    );

    final products = response.data!['products'] as List;
    return products
        .cast<Map<String, dynamic>>()
        .map(RemoteProduct.fromJson)
        .where((product) => category == null || product.category == category)
        .toList();
  }

  Future<List<CatalogCategory>> categories({CancelToken? cancelToken}) async {
    final response = await _dio.get<List<dynamic>>(
      '/products/categories',
      cancelToken: cancelToken,
    );

    return response.data!
        .cast<Map<String, dynamic>>()
        .map(CatalogCategory.fromJson)
        .toList();
  }

  Future<RemoteProduct> create(Map<String, dynamic> data) async =>
      RemoteProduct.fromJson(
        (await _dio.post<Map<String, dynamic>>(
          '/products/add',
          data: data,
        )).data!,
      );
  Future<RemoteProduct> update(int id, Map<String, dynamic> data) async =>
      RemoteProduct.fromJson(
        (await _dio.put<Map<String, dynamic>>(
          '/products/$id',
          data: data,
        )).data!,
      );
  Future<void> delete(int id) async {
    await _dio.delete('/products/$id');
  }

  Future<RemoteProduct> details(int id, {CancelToken? cancelToken}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/products/$id',
      cancelToken: cancelToken,
    );
    return RemoteProduct.fromJson(response.data!);
  }
}
