// Faço o pedido certo à DummyJSON, como buscar por phone ou consultar um
// produto pelo ID. Quando chega o JSON, transformo os dados em produtos que o
// app pode usar.

// No roteiro — Digite phone. O pedido enviado à DummyJSON usa q=phone. Cada
// produto que vem na resposta é preparado para aparecer como um card.

//busca de produto por nome ou palavra chave

import 'package:dio/dio.dart';

import '../domain/catalog_category.dart';
import '../domain/remote_product.dart';

/// Conhece o formato das respostas da DummyJSON e converte JSON em modelos.
class CatalogRemoteDataSource {
  /// Recebe o Dio já configurado pelo ApiClient para reutilizar a conexão HTTP.
  const CatalogRemoteDataSource(this._dio);

  final Dio _dio;

  /// Consulta produtos por texto ou categoria e converte o JSON em modelos tipados.
  Future<List<RemoteProduct>> list({
    String search = '',
    String? category,
    CancelToken? cancelToken,
  }) async {
    var endpoint = '/products';
    // Solicita todos os resultados para permitir consultas completas e cache local.
    final parameters = <String, dynamic>{'limit': 0};

    // Se texto e categoria vierem juntos, pesquisa pelo texto na API e filtra categoria abaixo.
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

    // A API envolve os resultados no campo products. Cada mapa vira um RemoteProduct.
    final products = response.data!['products'] as List;
    return products
        .cast<Map<String, dynamic>>()
        .map(RemoteProduct.fromJson)
        // Combina o filtro de categoria com a busca textual feita pela API.
        .where((product) => category == null || product.category == category)
        .toList();
  }

  /// Busca as categorias disponíveis na API para preencher o filtro de exploração.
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

  /// Busca um produto pelo ID e permite cancelar a requisição ao sair da tela.
  Future<RemoteProduct> details(int id, {CancelToken? cancelToken}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/products/$id',
      cancelToken: cancelToken,
    );
    return RemoteProduct.fromJson(response.data!);
  }
}
